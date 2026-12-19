/// Indeks piosenek do szukania podobnych i trafienia z niego: śpiewnik apki,
/// warsztat na stronie, paczka zgłoszeń. Jeden typ trafienia ([SongMatch])
/// i jedna kolejność ([compareSongMatches]) dla wszystkich trzech — różni się
/// tylko źródło ([MatchSource]).
library;

import 'dart:math';
import 'dart:typed_data';

import 'evidence.dart';
import 'level.dart';
import 'profile.dart';

part 'id_index.dart';

/// Skąd jest piosenka, do której coś jest podobne. Na trafieniu, nie na
/// indeksie: UI pokazuje jedną listę z dwóch indeksów, a przy każdej pozycji
/// podpis „w apce” / „w warsztacie”. Piosenkomat porównuje jeszcze
/// zgłoszenia jednej paczki — „w paczce”.
enum MatchSource {
  published('w apce'),
  workshop('w warsztacie'),
  batch('w paczce');

  const MatchSource(this.inText);

  /// Człon zdania: „„Barka” **w apce**: ten sam tytuł”.
  final String inText;
}

/// Jedno trafienie: piosenka (w typie, jaki trzyma indeks), jej id i tytuł,
/// skąd jest, i dowody. Id i tytuł są tu osobno, żeby lista trafień
/// z różnych indeksów dała się pokazać i posortować bez znajomości typu
/// piosenki. Poziom to reguła nad dowodami — liczona raz, przy pierwszym
/// odczycie, bo sortowanie i filtrowanie pytają o niego wielokrotnie.
class SongMatch<T> {
  final T song;
  final String id;
  final String title;
  final MatchSource source;
  final List<Similarity> similarities;

  SongMatch({
    required this.song,
    required this.id,
    required this.title,
    required this.similarities,
    this.source = MatchSource.published,
  });

  /// [probe] porównany z [song], której odcisk to [profile].
  SongMatch.of(SongSimilarityProfile probe, T song, SongSimilarityProfile profile,
      {MatchSource source = MatchSource.published})
      : this(
          song: song,
          id: profile.id,
          title: profile.title,
          similarities: compare(probe, profile),
          source: source,
        );

  late final MatchLevel? level = levelOf(similarities);

  /// Jak blisko są teksty — do sortowania w obrębie poziomu.
  late final double score = similarityScore(similarities);

  /// Gotowe zdanie do pastylki i raportu:
  /// `„Barka” w apce: ten sam tytuł, 12 wspólnych wersów, 4 nowe`.
  String get detail => '„$title” ${source.inText}: ${similaritiesText(similarities)}';
}

/// Od najsilniejszego: poziom, potem bliskość tekstów. Jedna reguła dla
/// listy z jednego indeksu i dla zszytej listy z kilku.
int compareSongMatches(SongMatch a, SongMatch b) {
  final byLevel = (a.level?.index ?? MatchLevel.values.length)
      .compareTo(b.level?.index ?? MatchLevel.values.length);
  if (byLevel != 0) return byLevel;
  return b.score.compareTo(a.score);
}

/// Spakowana lista numerów piosenek i waga IDF jednego słowa w [SimilarityIndex].
typedef _WordPosting = ({Int32List posting, double weight});

/// Piosenka i jej odcisk — wejście [SimilarityIndex]. Odcisk liczy ten, kto
/// buduje indeks: on wie, z czego (szkic, para z bazy) i czy ma go już
/// z poprzedniego razu.
typedef SimilarityEntry<T> = ({T song, SongSimilarityProfile profile});

/// Piosenki, z którymi porównujemy.
///
/// Dwa kroki: najpierw tanio wybieramy kandydatów (ten sam tytuł, id,
/// nagranie, a z odwróconego indeksu słów — najbliższe tekstem), potem
/// każdego porównujemy dokładnie ([compare]). Przy 2,5 tys. piosenek
/// i przeliczaniu z każdym znakiem w edytorze to jest różnica między
/// „nie widać” a „zacina się”.
class SimilarityIndex<T> implements SongIdLookup<T> {
  /// Tylu najbliższych po słowach porównujemy dokładnie, choćby byli daleko.
  static const int _nearest = 10;
  /// …a ponad nich każdego, kto jest przynajmniej tak blisko (Jaccard słów
  /// ważonych rzadkością). Piosenka z kilkunastoma wersjami w śpiewniku nie
  /// straci żadnej.
  static const double _nearEnough = 0.2;

  final List<T> songs;
  final List<SongSimilarityProfile> profiles;
  /// Wyszukiwanie po id — te same reguły, co w samodzielnym [SongIdIndex].
  final SongIdIndex<T> ids;
  final Map<String, List<int>> _byTitleKey = {};
  final Map<String, List<int>> _byYoutube = {};
  /// Tekst dosłownie → numery, tylko dla piosenek bez ani jednego słowa
  /// (`♪ ♪`, same kropki): odwrócony indeks słów ich nie widzi, a to jedyna
  /// droga do `identical`.
  final Map<String, List<int>> _byWordlessText = {};
  /// Słowo → numery piosenek, w których występuje.
  final Map<String, List<int>> _byWord = {};

  /// Indeks z [entries] jednym ciągiem. Odcisk jest prawie całym kosztem
  /// budowy (mapy to ułamek), więc kto trzyma odciski z poprzedniego razu,
  /// podaje je w [entries] i odbudowa po zmianie jednej piosenki kosztuje
  /// tyle, co odcisk tej jednej.
  SimilarityIndex(Iterable<SimilarityEntry<T>> entries) : this._(<T>[], entries);

  SimilarityIndex._(this.songs, Iterable<SimilarityEntry<T>> entries)
      : profiles = [],
        ids = SongIdIndex._empty(songs) {
    for (final e in entries) {
      _add(e);
    }
  }

  /// Jak konstruktor, ale co [slice] oddaje wątek. Na webie `compute` nie ma
  /// osobnego wątku, a odwrócony indeks słów 2,5 tys. piosenek i jego wagi
  /// liczone jednym ciągiem zamroziłyby stronę na start; tak strona żyje,
  /// a indeks dochodzi w tle. Odciski liczy wołający — też po kawałku.
  static Future<SimilarityIndex<T>> inSlices<T>(Iterable<SimilarityEntry<T>> entries,
      {Duration slice = const Duration(milliseconds: 12)}) async {
    final index = SimilarityIndex<T>._(<T>[], const []);
    final sw = Stopwatch()..start();
    Future<void> yieldIfDue() async {
      if (sw.elapsed < slice) return;
      await Future<void>.delayed(Duration.zero);
      sw.reset();
    }

    for (final e in entries) {
      index._add(e);
      await yieldIfDue();
    }
    final Float64List sums = Float64List(index.length);
    final Map<String, _WordPosting> postings = <String, _WordPosting>{};
    for (final MapEntry<String, List<int>> entry in index._byWord.entries) {
      index._addIdf(entry.key, entry.value, sums, postings);
      await yieldIfDue();
    }
    index._idfSumCache = sums;
    index._postingsCache = postings;
    return index;
  }

  void _add(SimilarityEntry<T> e) {
    final i = songs.length;
    final p = e.profile;
    songs.add(e.song);
    profiles.add(p);
    ids._add(i, p.id);
    for (final k in p.titleKeys) {
      _byTitleKey.putIfAbsent(k, () => []).add(i);
    }
    if (p.youtubeId.isNotEmpty) _byYoutube.putIfAbsent(p.youtubeId, () => []).add(i);
    if (p.words.isEmpty && p.text.isNotEmpty) _byWordlessText.putIfAbsent(p.text, () => []).add(i);
    for (final w in p.words) {
      _byWord.putIfAbsent(w, () => []).add(i);
    }
  }

  int get length => songs.length;
  bool get isEmpty => songs.isEmpty;

  @override
  IdHit<T>? lookupId(String id) => ids.lookupId(id);

  /// Patrz [SongIdIndex.byId].
  T? byId(String id) => ids.byId(id);

  /// Patrz [SongIdIndex.allById].
  List<T> allById(String id) => ids.allById(id);

  SongMatch<T> _match(int i, SongSimilarityProfile song, MatchSource source) =>
      SongMatch.of(song, songs[i], profiles[i], source: source);

  /// Porównanie ze **wskazaną** piosenką, nie z najbliższą — dokładnie po id.
  /// Tego używa piosenkomat, gdy apka powiedziała w zgłoszeniu, którą piosenkę
  /// autor poprawiał; id z rundy bez `@wykonawca` bierze najpierw z [lookupId],
  /// żeby wiedzieć, że to domysł. `null`, gdy takiego id nie ma.
  SongMatch<T>? matchTo(String songId, SongSimilarityProfile song, {MatchSource source = MatchSource.published}) {
    final i = ids._byId[songId]?.first;
    if (i == null) return null;
    return _match(i, song, source);
  }

  /// Rzadkość słowa: ln(1 + N/df), wygładzona tak, żeby mały indeks
  /// (warsztat, paczka) nie zerował wag.
  double _idf(int documents) => log(1 + (profiles.length + 1) / (documents + 1));

  /// Suma wag słów każdej piosenki — mianownik Jaccarda — oraz spakowane listy
  /// wystąpień słów z gotową wagą IDF. Liczone raz, po słowach: jeden `log` na
  /// słowo i płaski [Int32List] zamiast wielokrotnych `log` w każdym zapytaniu.
  void _ensureIdf() {
    if (_idfSumCache != null) return;
    final Float64List sums = Float64List(profiles.length);
    final Map<String, _WordPosting> postings = <String, _WordPosting>{};
    for (final MapEntry<String, List<int>> entry in _byWord.entries) {
      _addIdf(entry.key, entry.value, sums, postings);
    }
    _idfSumCache = sums;
    _postingsCache = postings;
  }

  Float64List? _idfSumCache;
  Map<String, _WordPosting>? _postingsCache;
  Float64List? _sharedBuf;

  void _addIdf(
    String word,
    List<int> posting,
    Float64List sums,
    Map<String, _WordPosting> postings,
  ) {
    final double weight = _idf(posting.length);
    final Int32List packed = Int32List.fromList(posting);
    for (int k = 0; k < packed.length; k++) {
      sums[packed[k]] += weight;
    }
    postings[word] = (posting: packed, weight: weight);
  }

  /// Najbliższe tekstem po słowach: Jaccard zbiorów słów ważonych rzadkością,
  /// liczony z odwróconego indeksu — gęsty licznik, a nie 2,5 tys. przecięć
  /// zbiorów. Częste słowa („i”, „się”, „nie”) ważą mało, więc nie ciągną
  /// wszystkiego do wszystkiego.
  Iterable<int> _nearestByWords(SongSimilarityProfile song) {
    final int n = profiles.length;
    if (n == 0) return const <int>[];
    _ensureIdf();
    final Float64List shared = _sharedBuf ??= Float64List(n);
    shared.fillRange(0, n, 0.0);
    final Map<String, _WordPosting> postings = _postingsCache!;
    final double missingWeight = _idf(0);
    double own = 0.0;
    for (final String w in song.words) {
      final _WordPosting? entry = postings[w];
      if (entry == null) {
        own += missingWeight;
        continue;
      }
      final double weight = entry.weight;
      own += weight;
      final Int32List posting = entry.posting;
      final int len = posting.length;
      for (int k = 0; k < len; k++) {
        shared[posting[k]] += weight;
      }
    }
    // Każdy dość bliski wchodzi, a z dalszych — tylu najbliższych, żeby
    // razem było [_nearest]. Bez sortowania wszystkich dotkniętych: częste
    // słowa („i”, „w”, „się”) dotykają prawie całego śpiewnika.
    final List<int> near = <int>[];
    final Int32List farIds = Int32List(_nearest);
    final Float64List farScores = Float64List(_nearest);
    int farLen = 0;
    double farMin = -1.0;
    final Float64List idfSum = _idfSumCache!;
    for (int i = 0; i < n; i++) {
      final double s = shared[i];
      if (s == 0.0) continue;
      final double score = s / (own + idfSum[i] - s);
      if (score >= _nearEnough) {
        near.add(i);
      } else if (near.length < _nearest && (farLen < _nearest || score > farMin)) {
        int at = farLen;
        while (at > 0 && farScores[at - 1] < score) {
          at--;
        }
        final int shiftEnd = farLen < _nearest ? farLen : _nearest - 1;
        for (int k = shiftEnd; k > at; k--) {
          farIds[k] = farIds[k - 1];
          farScores[k] = farScores[k - 1];
        }
        farIds[at] = i;
        farScores[at] = score;
        if (farLen < _nearest) farLen++;
        if (farLen == _nearest) farMin = farScores[_nearest - 1];
      }
    }
    final int takeFar = _nearest - near.length;
    if (takeFar <= 0 || farLen == 0) return near;
    final int limit = takeFar < farLen ? takeFar : farLen;
    for (int k = 0; k < limit; k++) {
      near.add(farIds[k]);
    }
    return near;
  }

  /// Kto w ogóle może mieć poziom: wspólny tytuł, id, nagranie, dosłowny
  /// tekst bez słów albo bliskość po słowach. Reszty nie trzeba porównywać.
  Set<int> _candidates(SongSimilarityProfile song) => {
        for (final k in song.titleKeys) ...?_byTitleKey[k],
        ...ids._candidates(song.id),
        if (song.youtubeId.isNotEmpty) ...?_byYoutube[song.youtubeId],
        if (song.words.isEmpty && song.text.isNotEmpty) ...?_byWordlessText[song.text],
        ..._nearestByWords(song),
      };

  /// **Wszystkie** trafienia z poziomem, od najsilniejszego. To zasila belkę
  /// i przeglądarkę — człowiek chce zobaczyć każdą kandydatkę. Najsilniejsze
  /// jest po treści, tytuł niczego tu nie przesądza: piosenka o tym samym
  /// tytule i innym tekście przegrywa z piosenką o tym samym tekście.
  ///
  /// [exclude] wyłącza piosenki, których nie ma sensu porównywać: samą
  /// siebie (ten sam obiekt w warsztacie) i pierwowzór poprawki, który UI
  /// pokazuje osobno.
  List<SongMatch<T>> matches(SongSimilarityProfile song,
      {MatchSource source = MatchSource.published, bool Function(T song)? exclude}) {
    final out = <SongMatch<T>>[];
    for (final i in _candidates(song)) {
      if (exclude != null && exclude(songs[i])) continue;
      final m = _match(i, song, source);
      if (m.level != null) out.add(m);
    }
    out.sort(compareSongMatches);
    return out;
  }
}

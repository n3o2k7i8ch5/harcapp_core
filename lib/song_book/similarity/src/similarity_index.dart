/// Indeks piosenek do szukania podobnych i trafienia z niego: śpiewnik apki,
/// warsztat na stronie, paczka zgłoszeń. Jeden typ trafienia ([SongMatch])
/// i jedna kolejność ([compareSongMatches]) dla wszystkich trzech — różni się
/// tylko źródło ([MatchSource]).
library;

import 'dart:math';
import 'dart:typed_data';

import 'package:harcapp_core/song_book/piosenkomat/piosenkomat_data.dart';
import 'package:harcapp_core/song_book/song_core.dart';
import 'package:harcapp_core/song_book/song_editor/song_raw.dart';

import 'evidence.dart';
import 'level.dart';
import 'profile.dart';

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

/// Jedno trafienie: pełna piosenka (nie tylko id i tytuł), skąd jest,
/// i dowody. Poziom to reguła nad dowodami — liczona raz, przy pierwszym
/// odczycie, bo sortowanie i filtrowanie pytają o niego wielokrotnie.
class SongMatch<T extends SongCore> {
  final T song;
  final MatchSource source;
  final List<Similarity> similarities;

  SongMatch({
    required this.song,
    required this.similarities,
    this.source = MatchSource.published,
  });

  late final MatchLevel? level = levelOf(similarities);

  /// Jak blisko są teksty — do sortowania w obrębie poziomu.
  late final double score = similarityScore(similarities);

  /// Gotowe zdanie do pastylki i raportu:
  /// `„Barka” w apce: ten sam tytuł, 12 wspólnych wersów, 4 nowe`.
  String get detail => '„${song.title}” ${source.inText}: ${similaritiesText(similarities)}';
}

/// Od najsilniejszego: poziom, potem bliskość tekstów. Jedna reguła dla
/// listy z jednego indeksu i dla zszytej listy z kilku.
int compareSongMatches(SongMatch a, SongMatch b) {
  final byLevel = (a.level?.index ?? MatchLevel.values.length)
      .compareTo(b.level?.index ?? MatchLevel.values.length);
  if (byLevel != 0) return byLevel;
  return b.score.compareTo(a.score);
}

/// Jak [SimilarityIndex.lookupId] trafiło. Id ma postać `o!_tytuł@wykonawca`,
/// a zmiana wykonawcy w apce zmienia id — zgłoszenie bywa sprzed niej.
enum IdLookup {
  /// Dokładnie to id — fakt.
  exact,
  /// Tylko bez członu `@wykonawca`, i tylko jedna piosenka — **domysł**.
  /// Wołający ma go oznaczyć, nie podawać jak trafienia.
  withoutPerformer,
  /// Bez `@wykonawca` pasuje kilka różnych piosenek — nic nie wybieramy.
  ambiguous,
}

/// Wynik [SimilarityIndex.lookupId]: piosenki i to, **jak** je znaleziono.
class IdHit<T extends SongCore> {
  final IdLookup how;
  /// [IdLookup.exact] i [IdLookup.withoutPerformer]: wszystkie pod znalezionym
  /// id (w warsztacie id potrafi się powtarzać). [IdLookup.ambiguous]:
  /// kandydaci, po jednym na każde id.
  final List<T> songs;

  const IdHit(this.how, this.songs);

  bool get isGuessed => how != IdLookup.exact;
}

/// Wyszukiwanie po id — wspólne dla pełnego indeksu ([SimilarityIndex]) i samego
/// indeksu id ([SongIdIndex]), żeby [correctionTargetLookupOf] działało
/// z każdym z nich tak samo.
abstract interface class SongIdLookup<T extends SongCore> {
  IdHit<T>? lookupId(String id);
}

/// Same id → piosenki, bez odcisków treści. Dla tego, kto pyta wyłącznie
/// o id (kolizje przy imporcie): zbudowanie go to kilka wpisów do map na
/// piosenkę, a nie odcisk całego tekstu.
///
/// [SimilarityIndex] trzyma taki indeks w środku — reguły wyszukiwania po id są
/// jedne, niezależnie od tego, którego indeksu używasz.
class SongIdIndex<T extends SongCore> implements SongIdLookup<T> {
  final List<T> songs;
  /// Id z chwili dodania — po nim grupujemy, nawet gdy piosenka zmieni id
  /// później (indeks odzwierciedla jeden stan, a nie pół na pół).
  final List<String> _ids = [];
  final Map<String, List<int>> _byId = {};
  /// Id bez członu `@wykonawca` → numery. Do drugiej rundy [lookupId] bez
  /// skanowania i bez `split` na każdej piosence.
  final Map<String, List<int>> _byBareId = {};

  SongIdIndex(this.songs) {
    for (var i = 0; i < songs.length; i++) {
      _add(i, songs[i].id);
    }
  }

  SongIdIndex._empty(this.songs);

  void _add(int i, String id) {
    _ids.add(id);
    if (id.isEmpty) return;
    _byId.putIfAbsent(id, () => []).add(i);
    _byBareId.putIfAbsent(_bare(id), () => []).add(i);
  }

  static String _bare(String id) => id.split('@').first;

  /// Kandydaci po id: dokładnie, a w braku — bez `@wykonawca`. Kandydaci,
  /// nie wniosek: tu także niejednoznaczne.
  Iterable<int> _candidates(String id) =>
      id.isEmpty ? const [] : (_byId[id] ?? _byBareId[_bare(id)] ?? const []);

  /// Jedno wyszukiwanie po id dla wszystkich — edytora i piosenkomatu —
  /// żeby ta sama poprawka nie miała w jednym miejscu celu, a w drugim nie.
  /// Dokładnie, a przy chybieniu bez członu `@wykonawca` (zgłoszenie bywa
  /// sprzed zmiany wykonawcy w apce); to drugie jest domysłem i wynik to mówi
  /// ([IdHit.how]). Kilka różnych piosenek bez `@wykonawca` → [IdLookup.ambiguous],
  /// nie pierwsza z brzegu. Puste id to nie id: `null`.
  @override
  IdHit<T>? lookupId(String id) {
    if (id.isEmpty) return null;
    if (_byId[id] case final exact?) {
      return IdHit(IdLookup.exact, [for (final i in exact) songs[i]]);
    }
    final bare = _byBareId[_bare(id)];
    if (bare == null) return null;
    final byFullId = <String, List<int>>{};
    for (final i in bare) {
      byFullId.putIfAbsent(_ids[i], () => []).add(i);
    }
    if (byFullId.length > 1) {
      return IdHit(IdLookup.ambiguous, [for (final ids in byFullId.values) songs[ids.first]]);
    }
    return IdHit(IdLookup.withoutPerformer, [for (final i in byFullId.values.single) songs[i]]);
  }

  /// **Wszystkie** piosenki pod dokładnie tym id — bez rundy bez
  /// `@wykonawca`. To jest kolizja id; dopasowanie po samym tytule-z-id
  /// kolizją nie jest.
  List<T> allByExactId(String id) => switch (lookupId(id)) {
        IdHit(how: IdLookup.exact, :final songs) => songs,
        _ => const [],
      };

  /// Piosenka po `lclId` ([lookupId]) — przy powtórzonym id pierwsza z listy,
  /// przy niejednoznacznym `null`. Czy to domysł, mówi dopiero [lookupId].
  T? byId(String id) => allById(id).firstOrNull;

  /// **Wszystkie** piosenki pod tym id ([lookupId]) — w warsztacie id potrafi
  /// się powtarzać, a wtedy „ta jedna” to za mało. Niejednoznaczne → pusto.
  List<T> allById(String id) => switch (lookupId(id)) {
        IdHit(how: IdLookup.exact || IdLookup.withoutPerformer, :final songs) => songs,
        _ => const [],
      };
}

/// Piosenki, z którymi porównujemy.
///
/// Dwa kroki: najpierw tanio wybieramy kandydatów (ten sam tytuł, id,
/// nagranie, a z odwróconego indeksu słów — najbliższe tekstem), potem
/// każdego porównujemy dokładnie ([compare]). Przy 2,5 tys. piosenek
/// i przeliczaniu z każdym znakiem w edytorze to jest różnica między
/// „nie widać” a „zacina się”.
class SimilarityIndex<T extends SongCore> implements SongIdLookup<T> {
  /// Tylu najbliższych po słowach porównujemy dokładnie, choćby byli daleko.
  static const int _nearest = 10;
  /// …a ponad nich każdego, kto jest przynajmniej tak blisko (Jaccard słów
  /// ważonych rzadkością). Piosenka z kilkunastoma wersjami w śpiewniku nie
  /// straci żadnej.
  static const double _nearEnough = 0.2;

  final List<T> songs;
  final List<SongProfile> profiles;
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

  /// [profileOf] daje odcisk piosenki — domyślnie liczy go od nowa. To on
  /// jest prawie całym kosztem budowy (mapy to ułamek), więc kto trzyma
  /// odciski z poprzedniego razu, podaje je tu i odbudowa po zmianie jednej
  /// piosenki kosztuje tyle, co odcisk tej jednej.
  SimilarityIndex(this.songs, {SongProfile Function(T song)? profileOf})
      : profiles = [],
        ids = SongIdIndex._empty(songs) {
    final of = profileOf ?? SongProfile.new;
    for (var i = 0; i < songs.length; i++) {
      _add(i, of(songs[i]));
    }
  }

  SimilarityIndex._empty(this.songs)
      : profiles = [],
        ids = SongIdIndex._empty(songs);

  /// Jak konstruktor, ale co [slice] oddaje wątek. Na webie `compute` nie ma
  /// osobnego wątku, a odciski 2,5 tys. piosenek, odwrócony indeks słów
  /// i ich wagi liczone jednym ciągiem zamroziłyby stronę na start; tak strona
  /// żyje, a indeks dochodzi w tle.
  static Future<SimilarityIndex<T>> inSlices<T extends SongCore>(List<T> songs,
      {Duration slice = const Duration(milliseconds: 12)}) async {
    final index = SimilarityIndex<T>._empty(songs);
    final sw = Stopwatch()..start();
    Future<void> yieldIfDue() async {
      if (sw.elapsed < slice) return;
      await Future<void>.delayed(Duration.zero);
      sw.reset();
    }

    for (var i = 0; i < songs.length; i++) {
      index._add(i, SongProfile(songs[i]));
      await yieldIfDue();
    }
    final sums = Float64List(songs.length);
    for (final posting in index._byWord.values) {
      index._addIdf(posting, sums);
      await yieldIfDue();
    }
    index._idfSumCache = sums;
    return index;
  }

  void _add(int i, SongProfile p) {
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

  SongMatch<T> _match(int i, SongProfile song, MatchSource source) => SongMatch(
        song: songs[i],
        source: source,
        similarities: compare(song, profiles[i]),
      );

  /// Porównanie ze **wskazaną** piosenką, nie z najbliższą — dokładnie po id.
  /// Tego używa piosenkomat, gdy apka powiedziała w zgłoszeniu, którą piosenkę
  /// autor poprawiał; id z rundy bez `@wykonawca` bierze najpierw z [lookupId],
  /// żeby wiedzieć, że to domysł. `null`, gdy takiego id nie ma.
  SongMatch<T>? matchTo(String songId, SongProfile song, {MatchSource source = MatchSource.published}) {
    final i = ids._byId[songId]?.first;
    if (i == null) return null;
    return _match(i, song, source);
  }

  /// Rzadkość słowa: ln(1 + N/df), wygładzona tak, żeby mały indeks
  /// (warsztat, paczka) nie zerował wag.
  double _idf(int documents) => log(1 + (profiles.length + 1) / (documents + 1));

  /// Suma wag słów każdej piosenki — mianownik Jaccarda. Liczona po słowach,
  /// nie po piosenkach: jeden `log` na słowo zamiast wyszukiwania w mapie
  /// dla każdego słowa każdej piosenki.
  List<double> get _idfSum => _idfSumCache ??= () {
        final sums = Float64List(profiles.length);
        for (final posting in _byWord.values) {
          _addIdf(posting, sums);
        }
        return sums;
      }();
  List<double>? _idfSumCache;

  void _addIdf(List<int> posting, Float64List sums) {
    final weight = _idf(posting.length);
    for (final i in posting) {
      sums[i] += weight;
    }
  }

  /// Najbliższe tekstem po słowach: Jaccard zbiorów słów ważonych rzadkością,
  /// liczony z odwróconego indeksu — gęsty licznik, a nie 2,5 tys. przecięć
  /// zbiorów. Częste słowa („i”, „się”, „nie”) ważą mało, więc nie ciągną
  /// wszystkiego do wszystkiego.
  Iterable<int> _nearestByWords(SongProfile song) {
    final shared = Float64List(profiles.length);
    final touched = <int>[];
    var own = 0.0;
    for (final w in song.words) {
      final posting = _byWord[w];
      final weight = _idf(posting?.length ?? 0);
      own += weight;
      if (posting == null) continue;
      for (final i in posting) {
        if (shared[i] == 0) touched.add(i);
        shared[i] += weight;
      }
    }
    // Każdy dość bliski wchodzi, a z dalszych — tylu najbliższych, żeby
    // razem było [_nearest]. Bez sortowania wszystkich dotkniętych: częste
    // słowa („i”, „w”, „się”) dotykają prawie całego śpiewnika.
    final near = <int>[];
    final far = <(int, double)>[]; // najbliżsi z dalszych, od najbliższego
    final idfSum = _idfSum;
    for (final i in touched) {
      final score = shared[i] / (own + idfSum[i] - shared[i]);
      if (score >= _nearEnough) {
        near.add(i);
      } else if (far.length < _nearest || score > far.last.$2) {
        var at = far.length;
        while (at > 0 && far[at - 1].$2 < score) {
          at--;
        }
        far.insert(at, (i, score));
        if (far.length > _nearest) far.removeLast();
      }
    }
    return [...near, for (final (i, _) in far.take(max(0, _nearest - near.length))) i];
  }

  /// Kto w ogóle może mieć poziom: wspólny tytuł, id, nagranie, dosłowny
  /// tekst bez słów albo bliskość po słowach. Reszty nie trzeba porównywać.
  Set<int> _candidates(SongProfile song) => {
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
  List<SongMatch<T>> matches(SongProfile song,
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

/// Którą piosenkę z [index] [song] **deklaruje**, że poprawia — albo `null`,
/// gdy nic nie deklaruje albo pierwowzoru nie ma w indeksie.
///
/// Szukamy **po id, nie po tytule**: poprawka wolno zmienia tytuł, a dalej
/// dotyczy tej samej piosenki. Dwa źródła deklaracji: `correctionTarget` ze
/// śladu piosenkomatu i `basedOnSongId` z JSON-a piosenki (piosenka własna
/// pamięta, z czego powstała). Sama kolizja id deklaracją **nie jest** — nowa
/// piosenka o zajętym id to konflikt, nie poprawka; o nim mówi dowód
/// [SameId] w [SimilarityIndex.matches].
T? correctionTargetOf<T extends SongCore>(SongCore song, SongIdLookup<T> index) =>
    correctionTargetLookupOf(song, index)?.song;

/// To samo, co [correctionTargetOf], plus **czy to domysł**: pierwowzór
/// znaleziony dopiero bez członu `@wykonawca` ([IdLookup.withoutPerformer])
/// albo cel, który piosenkomat sam zgadł (`correction_target_guessed`).
/// Przy kilku pasujących bez wykonawcy nic nie wybieramy — `null`.
({T song, bool guessed})? correctionTargetLookupOf<T extends SongCore>(
    SongCore song, SongIdLookup<T> index) {
  final data = song is SongRaw ? song.piosenkomatData : null;
  final basedOnSongId = song is SongRaw ? song.basedOnSongId : null;

  // Ślad piosenkomatu jest rozstrzygający: piosenka zgłoszona jako „nowa”
  // nie jest poprawką, choćby niosła `basedOnSongId` — przerobiona z cudzej
  // i wysłana jako nowa też je ma, a to żadna deklaracja.
  if (data != null && data.kind != SubmissionKind.correction) return null;

  // Po wszystkich pod tym id, nie po pierwszym: w warsztacie id się
  // powtarza, a sąsiad pod tym samym id to kolizja, nie pierwowzór — tak
  // samo jak sama piosenka.
  ({T song, bool guessed})? declared(String? id) {
    if (id == null || id.isEmpty) return null;
    final hit = index.lookupId(id);
    if (hit == null || hit.how == IdLookup.ambiguous) return null;
    for (final found in hit.songs) {
      if (!identical(found, song)) return (song: found, guessed: hit.isGuessed);
    }
    return null;
  }

  // Piosenkomat zapisuje id już rozwiązane, więc lookup trafia po nim
  // dokładnie — o tym, że cel zgadł, mówi dopiero jego znacznik.
  if (declared(data?.correctionTarget) case final hit?) {
    return (song: hit.song, guessed: hit.guessed || data!.correctionTargetGuessed);
  }
  return declared(basedOnSongId);
}

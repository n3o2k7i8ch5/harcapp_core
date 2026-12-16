// Szukanie piosenki po id (`lclId`) — jedne reguły dla pełnego indeksu
// podobnych i dla samego indeksu id. Część biblioteki indeksu, bo ten
// dopisuje id do środka indeksu id.
part of 'similarity_index.dart';

/// Jak [SongIdLookup.lookupId] trafiło. Id ma postać `o!_tytuł@wykonawca`,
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

/// Wynik [SongIdLookup.lookupId]: piosenki i to, **jak** je znaleziono.
class IdHit<T> {
  final IdLookup how;
  /// [IdLookup.exact] i [IdLookup.withoutPerformer]: wszystkie pod znalezionym
  /// id (w warsztacie id potrafi się powtarzać). [IdLookup.ambiguous]:
  /// kandydaci, po jednym na każde id.
  final List<T> songs;

  const IdHit(this.how, this.songs);

  bool get isGuessed => how != IdLookup.exact;
}

/// Wyszukiwanie po id — wspólne dla pełnego indeksu ([SimilarityIndex])
/// i samego indeksu id ([SongIdIndex]), żeby szukanie pierwowzoru poprawki
/// działało z każdym z nich tak samo.
abstract interface class SongIdLookup<T> {
  IdHit<T>? lookupId(String id);
}

/// Same id → piosenki, bez odcisków treści. Dla tego, kto pyta wyłącznie
/// o id (kolizje przy imporcie): zbudowanie go to kilka wpisów do map na
/// piosenkę, a nie odcisk całego tekstu.
///
/// [SimilarityIndex] trzyma taki indeks w środku — reguły wyszukiwania po id
/// są jedne, niezależnie od tego, którego indeksu używasz.
class SongIdIndex<T> implements SongIdLookup<T> {
  final List<T> songs;
  /// Id z chwili dodania — po nim grupujemy, nawet gdy piosenka zmieni id
  /// później (indeks odzwierciedla jeden stan, a nie pół na pół).
  final List<String> _ids = [];
  final Map<String, List<int>> _byId = {};
  /// Id bez członu `@wykonawca` → numery. Do drugiej rundy [lookupId] bez
  /// skanowania i bez `split` na każdej piosence.
  final Map<String, List<int>> _byBareId = {};

  /// [idOf] daje id piosenki — indeks nie zna jej typu.
  SongIdIndex(this.songs, String Function(T song) idOf) {
    for (var i = 0; i < songs.length; i++) {
      _add(i, idOf(songs[i]));
    }
  }

  /// Id dopisuje [SimilarityIndex] — bierze je z odcisków.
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

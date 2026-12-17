// Bez Fluttera: warunki puli w zapytaniach do każdej bazy ze wspólnym
// schematem piosenek (`SongTables`).

import 'package:drift/drift.dart';

import '../song_pool.dart';

/// Warunek „id piosenki z puli [pool]”. Oficjalne i ukryte to przedział:
/// przedrostek ≤ id < przedrostek z ostatnim znakiem o jeden dalej. SQLite
/// porównuje napisy bajtami (BINARY), więc przedział to dokładnie id z tym
/// przedrostkiem, a czyta go z indeksu klucza — bez przeglądania całej
/// tabeli. Własne — id spoza obu przedziałów.
Expression<bool> songInPool(Expression<String> id, SongPool pool){
  Expression<bool> inRange(SongPool pool){
    final (String from, String to) = songIdRange(pool);
    return id.isBiggerOrEqualValue(from) & id.isSmallerThanValue(to);
  }
  return switch(pool){
    SongPool.official || SongPool.hidden => inRange(pool),
    SongPool.own => inRange(SongPool.official).not() & inRange(SongPool.hidden).not(),
  };
}

/// Przedział id puli z przedrostkiem ([songInPool]): `[od, do)`. Własne
/// przedrostka nie mają — dla nich błąd.
(String, String) songIdRange(SongPool pool){
  if(pool.isOwn) throw ArgumentError.value(pool, 'pool', 'własne piosenki nie mają przedrostka id');
  final String prefix = pool.idPrefix;
  final int last = prefix.codeUnitAt(prefix.length - 1);
  // Kolejny znak ASCII to kolejny bajt UTF-8.
  assert(last < 0x7F);
  return (prefix, prefix.substring(0, prefix.length - 1) + String.fromCharCode(last + 1));
}

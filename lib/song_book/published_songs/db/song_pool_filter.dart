// Bez Fluttera: warunek puli w zapytaniach do bazy śpiewnika
// ([PublishedSongsDb]).

import 'package:drift/drift.dart';

import '../../song_pool.dart';

/// Warunek „id z puli [pool]” (oficjalnej lub ukrytej; baza śpiewnika nie ma
/// własnych): przedział przedrostek ≤ id < przedrostek z ostatnim znakiem
/// o 1 dalej. SQLite porównuje napisy bajtami (BINARY), więc to dokładnie id
/// z przedrostkiem, czytane z indeksu klucza bez przeglądania tabeli.
Expression<bool> songInPool(Expression<String> id, SongPool pool){
  final (String from, String to) = songIdRange(pool);
  return id.isBiggerOrEqualValue(from) & id.isSmallerThanValue(to);
}

/// Przedział id puli z przedrostkiem ([songInPool]): `[od, do)`. Własne
/// przedrostka nie mają — dla nich błąd.
(String, String) songIdRange(SongPool pool){
  if(pool.isOwn) throw ArgumentError.value(pool, 'pool', 'songIdRange: własne piosenki nie mają przedrostka id');
  final String prefix = pool.idPrefix;
  final int last = prefix.codeUnitAt(prefix.length - 1);
  // Kolejny znak ASCII to kolejny bajt UTF-8.
  assert(last < 0x7F);
  return (prefix, prefix.substring(0, prefix.length - 1) + String.fromCharCode(last + 1));
}

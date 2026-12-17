// Bez Fluttera: wspólne odczytywanie wartości z wierszy tabel piosenek —
// dla nagłówków ([readSongHeaders]) i dla pełnych piosenek.

import 'dart:convert';

/// [decode] piosenki [id]; zepsute dane — [FormatException] z id, a nie
/// błąd typu w środku składania.
T decodingSong<T>(String id, T Function() decode){
  try {
    return decode();
  } on FormatException catch(e){
    throw FormatException('$id: ${e.message}');
  } on TypeError catch(e){
    throw FormatException('$id: zepsute dane w bazie ($e)');
  }
}

/// Lista napisów z kolumny JSON.
List<String> jsonStrings(String json) => switch(jsonDecode(json)){
  final List list when list.every((e) => e is String) => List<String>.from(list),
  final other => throw FormatException('jsonStrings: to nie lista napisów: $other'),
};

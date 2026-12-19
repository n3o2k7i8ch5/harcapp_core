// Bez Fluttera: wspólne czytanie wartości z wierszy (nagłówki i pełne piosenki).

import 'dart:convert';

/// [decode] piosenki [id]; zepsute dane — [FormatException] z id, a nie
/// błąd typu w środku składania.
T decodingSong<T>(String id, T Function() decode){
  try {
    return decode();
  } on FormatException catch(e){
    throw FormatException('$id: ${e.message}');
  } on TypeError catch(e){
    throw FormatException('decodingSong: $id: zepsute dane w bazie ($e)');
  }
}

List<String> jsonStrings(String json) => switch(jsonDecode(json)){
  final List list when list.every((e) => e is String) => List<String>.from(list),
  final other => throw FormatException('jsonStrings: to nie lista napisów: $other'),
};

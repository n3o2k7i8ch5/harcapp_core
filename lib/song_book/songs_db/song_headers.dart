// Bez Fluttera: odczyt nagłówków ([SongHeaders]) — ten sam kod w apce, na
// stronie i w narzędziach, na każdej bazie ze wspólnym schematem piosenek
// ([SongTables]).

import 'dart:convert';

import 'package:drift/drift.dart';

import '../song.dart';
import 'songs_schema.dart';

/// Nagłówki wszystkich piosenek w bazie w kolejności [SongIndex.position]
/// (pule przemieszane — każda ma własną kolejność), z widoku [SongHeaders].
/// [errors] — id piosenek, których nagłówka nie dało się odczytać.
Future<({List<SongHeader> headers, List<String> errors})> readSongHeaders(SongTables db) async {
  final List<SongHeaderRow> rows = await (db.select(db.songHeaders)
    ..orderBy([(h) => OrderingTerm.asc(h.position)])
  ).get();
  final List<SongHeader> headers = [];
  final List<String> errors = [];
  for(final row in rows){
    try {
      headers.add(decodingSong(row.id, () => SongHeader(
        id: row.id,
        title: row.title,
        performers: jsonStrings(row.performers),
        tags: jsonStrings(row.tags),
        youtubeVideoId: row.ytVideoId,
        hasChords: row.hasChords,
      )));
    } on FormatException {
      errors.add(row.id);
    }
  }
  return (headers: headers, errors: errors);
}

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

/// Lista napisów z kolumny JSON (też dla odczytu pełnych piosenek).
List<String> jsonStrings(String json) => switch(jsonDecode(json)){
  final List list when list.every((e) => e is String) => List<String>.from(list),
  final other => throw FormatException('jsonStrings: to nie lista napisów: $other'),
};

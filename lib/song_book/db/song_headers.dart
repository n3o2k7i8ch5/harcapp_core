// Bez Fluttera: odczyt nagłówków ([SongHeaders]) — ten sam kod w apce, na
// stronie i w narzędziach, na każdej bazie ze wspólnym schematem piosenek
// ([SongTables]).

import 'package:drift/drift.dart';

import '../song.dart';
import 'row_decoding.dart';
import 'songs_schema.dart';

/// Nagłówki wszystkich piosenek w bazie w kolejności [SongIndex.position]
/// (pule przemieszane — każda ma własną kolejność), z widoku [SongHeaders].
/// [errors] — id piosenek, których nagłówka nie dało się odczytać.
Future<({List<SongHeader> headers, List<String> errors})> readSongHeaders(SongTables tables) async {
  final List<SongHeaderRow> rows = await (tables.select(tables.songHeaders)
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

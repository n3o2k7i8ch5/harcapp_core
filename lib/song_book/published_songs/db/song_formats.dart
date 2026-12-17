// Bez Fluttera: tabelę wypełnia generator śpiewnika
// (`tool/published_songs.dart`).

import 'package:drift/drift.dart';

import '../../song.dart';
import '../../song_map_keys.dart';
import '../../song_text.dart';
import '../../db/songs_schema.dart';
import 'song_formats.drift.dart';

export 'song_formats.drift.dart';

/// Format zapisu piosenki śpiewnika (`SongFormat`), gdy inny niż stary:
/// wiersz tylko dla takich piosenek, więc reszta bazy jest jak bez tej tabeli.
/// Strofy piosenki w formacie `syl` leżą w `song_parts` jak zwykłe: zapis `syl`
/// w kolumnie `text`, a `chords` puste — tekst i chwyty starego formatu
/// wylicza się z `syl`.
///
/// Tylko w bazie śpiewnika: piosenki własne są w starym formacie, a wspólny
/// schemat ([SongTables]) zostaje bez zmian.
@DataClassName('SongFormatRow')
class SongFormats extends Table{
  TextColumn get songId => text().references(Songs, #id, onDelete: KeyAction.cascade)();
  /// [SongFormat.key].
  TextColumn get name => text()();
  /// [SongFormat.version].
  IntColumn get version => integer()();

  @override
  Set<Column> get primaryKey => {songId};

  @override
  bool get withoutRowId => true;
}

/// Wiersz [SongFormats] piosenki [song]; `null` — stary format, bez wiersza.
SongFormatsCompanion? songFormatRow(Song song) => switch(song.content.body.format){
  SongFormat.lines => null,
  final format => SongFormatsCompanion.insert(songId: song.id, name: format.key!, version: format.version!),
};

/// Format z wiersza (`SongFormat.fromMap`: nieznany — [FormatException]).
SongFormat songFormatOfRow(SongFormatRow row) =>
    SongFormat.fromMap({SongKeys.PARAM_FORMAT_NAME: row.name, SongKeys.PARAM_FORMAT_VERSION: row.version});

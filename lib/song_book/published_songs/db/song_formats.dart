// Bez Fluttera: tabelę wypełnia generator śpiewnika
// (`tool/published_songs.dart`).

import 'package:drift/drift.dart';

import '../../song.dart';
import '../../song_map_keys.dart';
import '../../song_text.dart';
import '../../db/songs_schema.dart';
import 'song_formats.drift.dart';

export 'song_formats.drift.dart';

/// Format zapisu piosenki śpiewnika (`SongFormat`): wiersz dla każdej
/// piosenki, jak pole `format` w jej YAML-u. Strofy piosenki w formacie
/// `inline` leżą w `song_parts` jak zwykłe: tekst z chwytami w kolumnie
/// `text`, a `chords` puste — chwyty w kolumnie wylicza się z tekstu.
///
/// Tylko w bazie śpiewnika: piosenki własne są zawsze w formacie `column`,
/// a wspólny schemat ([SongTables]) zostaje bez zmian.
@DataClassName('SongFormatRow')
class SongFormats extends Table{
  TextColumn get songId => text().references(Songs, #id, onDelete: KeyAction.cascade)();
  /// [SongFormat.formatName].
  TextColumn get name => text()();
  /// [SongFormat.version].
  IntColumn get version => integer()();

  @override
  Set<Column> get primaryKey => {songId};

  @override
  bool get withoutRowId => true;
}

/// Wiersz [SongFormats] piosenki [song].
SongFormatsCompanion songFormatRow(Song song) => SongFormatsCompanion.insert(
  songId: song.id,
  name: song.content.body.format.formatName,
  version: song.content.body.format.version,
);

/// Format z wiersza (`SongFormat.fromMap`: nieznany — [FormatException]).
SongFormat songFormatOfRow(SongFormatRow row) =>
    SongFormat.fromMap({SongKeys.PARAM_FORMAT_NAME: row.name, SongKeys.PARAM_FORMAT_VERSION: row.version});

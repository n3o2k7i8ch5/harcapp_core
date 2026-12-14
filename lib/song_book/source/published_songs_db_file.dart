import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:drift/native.dart';
import 'package:sqlite3/sqlite3.dart';

import '../repository/published_song_rows.dart';
import '../repository/song_db.dart';
import '../song_pool.dart';
import 'published_songs_yaml.dart';

/// Piosenka z pliku bazy śpiewnika: pula, id i mapa piosenki (jak w YAML-u,
/// bez id).
typedef PublishedSongEntry = ({SongPool pool, String id, Map song});

/// Plik bazy śpiewnika na dysku: budowanie z YAML-i (generator) i odczyt
/// (narzędzia, testy). Apka i strona otwierają ten sam plik z assetów przez
/// `DriftSongRepository`.
///
/// Bez Fluttera, ale z `dart:io` — nie na webie.
class PublishedSongsDbFile{

  PublishedSongsDbFile._();

  /// Wersja śpiewnika: skrót piosenek obu pul i schematu bazy. Zmienia się
  /// z każdą zmianą piosenki albo schematu — po niej apka poznaje, że ma
  /// podmienić plik bazy.
  static String versionOf(PublishedSongsYaml book) {
    final String content = jsonEncode({
      'schema': SongDb.schema,
      'official': [for(final (id, song) in book.official) [id, song]],
      'hidden': [for(final (id, song) in book.hidden) [id, song]],
    });
    return sha256.convert(utf8.encode(content)).toString().substring(0, 16);
  }

  /// Buduje plik bazy [path] z [book] od zera, z wersją [versionOf].
  /// Rzuca, gdy któraś piosenka nie daje się odczytać — śpiewnik z dziurą nie
  /// powinien wyjść do apki.
  static Future<void> build(PublishedSongsYaml book, String path) async {
    final List<SongsCompanion> rows = [];
    for(final (pool, songs) in [(SongPool.official, book.official), (SongPool.hidden, book.hidden)])
      for(final (i, (id, song)) in songs.indexed){
        try {
          rows.add(publishedSongRow(pool: pool, id: id, position: i, song: song));
        } on Object catch(e){
          throw FormatException('$id: nie da się odczytać piosenki ($e)');
        }
      }

    final File file = File(path);
    if(file.existsSync()) file.deleteSync();
    file.parent.createSync(recursive: true);
    final SongDb db = SongDb(NativeDatabase(file));
    try {
      await db.batch((b) => b.insertAll(db.songs, rows));
      await db.writeInfo(SongDb.versionKey, versionOf(book));
      await db.customStatement('VACUUM');
    } finally {
      await db.close();
    }
  }

  /// Wersja zapisana w pliku bazy [path]. `null`, gdy pliku nie ma albo to
  /// nie baza śpiewnika (np. wskaźnik LFS bez pobranego pliku).
  static String? versionIn(String path) {
    if(!File(path).existsSync()) return null;
    try {
      final Database db = sqlite3.open(path, mode: OpenMode.readOnly);
      try {
        final ResultSet rows = db.select('SELECT value FROM book_info WHERE key = ?', [SongDb.versionKey]);
        return rows.isEmpty? null: rows.first['value'] as String;
      } finally {
        db.dispose();
      }
    } on SqliteException {
      return null;
    }
  }

  /// Piosenki z pliku bazy [path] w kolejności śpiewnika: najpierw oficjalne,
  /// potem ukryte.
  static List<PublishedSongEntry> read(String path) {
    if(!File(path).existsSync()) throw FileSystemException('Nie ma pliku bazy śpiewnika', path);
    final Database db = sqlite3.open(path, mode: OpenMode.readOnly);
    try {
      return [
        for(final pool in const [SongPool.official, SongPool.hidden])
          for(final row in db.select('SELECT id, code FROM songs WHERE pool = ? ORDER BY position', [pool.name]))
            (pool: pool, id: row['id'] as String, song: jsonDecode(row['code'] as String) as Map),
      ];
    } finally {
      db.dispose();
    }
  }

}

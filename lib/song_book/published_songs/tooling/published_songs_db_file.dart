import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:sqlite3/sqlite3.dart';

import '../../../comm_classes/bundled_db/bundled_db_file.dart';
import '../../song_pool.dart';
import '../db/published_songs_db.dart';
import '../published_songs_codec.dart';
import 'published_songs_yaml.dart';

/// Piosenka z pliku bazy śpiewnika: pula, id i mapa piosenki (jak w YAML-u,
/// bez id).
typedef PublishedSongEntry = ({SongPool pool, String id, Map song});

/// Plik bazy śpiewnika na dysku: budowanie z YAML-i (generator) i odczyt
/// (narzędzia, testy). Apka i strona otwierają ten sam plik z assetów przez
/// `DriftPublishedSongsStore`.
///
/// Bez Fluttera, ale z `dart:io` — nie na webie.
class PublishedSongsDbFile{

  PublishedSongsDbFile._();

  /// Plik bazy w assetach `harcapp_core` i jego wersja ([BundledDbFile]).
  static const BundledDbFile bundled = BundledDbFile(
    dbPath: PublishedSongsYaml.dbFile,
    versionPath: PublishedSongsYaml.versionFile,
    infoTable: PublishedSongsDb.infoTable,
  );

  /// Buduje plik bazy z [yaml] i podmienia go w assetach, gdy zawartość się
  /// zmieniła ([BundledDbFile.update]). Zwraca, czy podmienił.
  static Future<bool> update(PublishedSongsYaml yaml, {bool force = false}) =>
      bundled.update((path) => build(yaml, path), force: force);

  /// Czy plik bazy w assetach zgadza się z [yaml].
  static Future<bool> isUpToDate(PublishedSongsYaml yaml) =>
      bundled.isUpToDate((path) => build(yaml, path));

  /// Buduje plik bazy [path] z [yaml] od zera, bez wersji — tę wpisuje
  /// [BundledDbFile]. Rzuca, gdy któraś piosenka nie daje się odczytać — śpiewnik z dziurą nie
  /// powinien wyjść do apki.
  static Future<void> build(PublishedSongsYaml yaml, String path) async {
    final List<SongsCompanion> rows = [];
    for(final (pool, songs) in [(SongPool.official, yaml.official), (SongPool.hidden, yaml.hidden)])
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
    final PublishedSongsDb db = PublishedSongsDb(NativeDatabase(file));
    try {
      await db.batch((b) => b.insertAll(db.songs, rows));
    } finally {
      await db.close();
    }
  }

  /// Wersja zapisana w pliku bazy [path]. `null`, gdy pliku nie ma albo to
  /// nie baza śpiewnika (np. wskaźnik LFS bez pobranego pliku).
  static String? versionIn(String path) =>
      BundledDbFile.readVersion(path, infoTable: PublishedSongsDb.infoTable);

  /// Piosenki z pliku bazy [path] w kolejności śpiewnika: najpierw oficjalne,
  /// potem ukryte.
  static List<PublishedSongEntry> read(String path) {
    if(!File(path).existsSync()) throw FileSystemException('Nie ma pliku bazy śpiewnika', path);
    final Database db = sqlite3.open(path, mode: OpenMode.readOnly);
    try {
      return [
        for(final pool in const [SongPool.official, SongPool.hidden])
          for(final row in db.select('SELECT id, header_map, body FROM songs WHERE pool = ? ORDER BY position', [pool.name]))
            (pool: pool, id: row['id'] as String, song: songMapOf(row['header_map'] as String, row['body'] as Uint8List)),
      ];
    } finally {
      db.close();
    }
  }

}

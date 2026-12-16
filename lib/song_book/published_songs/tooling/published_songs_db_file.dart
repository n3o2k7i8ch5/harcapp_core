import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:sqlite3/sqlite3.dart';

import '../../../comm_classes/bundled_db/bundled_db_file.dart';
import '../../parse_song.dart';
import '../../song_map_keys.dart';
import '../db/published_songs_db.dart';
import '../published_songs_codec.dart';
import 'published_songs_yaml.dart';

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
  static Future<bool> update(PublishedSongsYaml yaml) =>
      bundled.update((path) => build(yaml, path));

  /// Czy plik bazy w assetach zgadza się z [yaml].
  static Future<bool> isUpToDate(PublishedSongsYaml yaml) =>
      bundled.isUpToDate((path) => build(yaml, path));

  /// Buduje plik bazy [path] z [yaml] od zera, bez wersji — tę wpisuje
  /// [BundledDbFile]. Śpiewnik z dziurą nie powinien wyjść do apki, więc
  /// rzuca, gdy:
  /// - piosenki nie da się odczytać ([FormatException]);
  /// - baza zgubiłaby albo zmieniła coś z pliku piosenki ([SongFileError]);
  /// - piosenka odczytana z gotowej bazy nie jest tą z YAML-a ([StateError]).
  static Future<void> build(PublishedSongsYaml yaml, String path) async {
    final List<ParsedSong> songs = [];
    final List<PublishedSongRows> rows = [];
    for(final pool in [yaml.official, yaml.hidden])
      for(final (i, (id, song)) in pool.indexed){
        final ParsedSong parsed;
        try {
          parsed = parseSong(id, song);
        } on Object catch(e){
          throw FormatException('$id: nie da się odczytać piosenki ($e)');
        }
        if(songMapLoss(song, songToMap(parsed)) case final loss?)
          throw SongFileError(PublishedSongsYaml.pathOf(id), loss);
        songs.add(parsed);
        rows.add(publishedSongRows(parsed, position: i, key: rows.length + 1));
      }

    final File file = File(path);
    if(file.existsSync()) file.deleteSync();
    file.parent.createSync(recursive: true);
    final PublishedSongsDb db = PublishedSongsDb(NativeDatabase(file));
    try {
      await db.batch((b){
        b.insertAll(db.songs, [for(final r in rows) r.song]);
        b.insertAll(db.songIndex, [for(final r in rows) r.index]);
        b.insertAll(db.songParts, [for(final r in rows) ...r.parts]);
        b.insertAll(db.songContributors, [for(final r in rows) ...r.contributors]);
        for(final r in rows)
          for(final (:rowId, :words) in r.search)
            b.customStatement('INSERT INTO ${PublishedSongsDb.searchTable} (rowid, words) VALUES (?, ?)', [rowId, words]);
      });
      // Indeks w jednym kawałku: mniejszy plik i szybsze szukanie, a baza
      // śpiewnika i tak się nie zmienia.
      await db.customStatement("INSERT INTO ${PublishedSongsDb.searchTable} (${PublishedSongsDb.searchTable}) VALUES ('optimize')");
    } finally {
      await db.close();
    }
    await _verify(path, songs);
  }

  /// Każda piosenka z bazy — cała i sam nagłówek ze spisu — taka, jak
  /// z YAML-a, odczytana tym samym kodem, co w apce. Porównuje zapisy
  /// piosenek ([songToMap]): oddają wszystko, co wie parser, więc różne
  /// piosenki mają różne zapisy.
  static Future<void> _verify(String path, List<ParsedSong> expected) => _withDb(path, (db) async {
    final List<ParsedSong> stored = await _readAll(db);
    final (:headers, :errors) = await readPublishedSongHeaders(db);
    if(errors.isNotEmpty)
      throw StateError('Nagłówki nie do odczytania: ${errors.join(', ')}');
    final Map<String, SongHeader> headersById = {for(final header in headers) header.id: header};
    if(stored.length != expected.length || headersById.length != expected.length)
      throw StateError('Baza ma ${stored.length} piosenek, a YAML-e ${expected.length}');
    for(final (i, song) in expected.indexed){
      final String id = song.header.id;
      if(stored[i].header.id != id)
        throw StateError('$id: w bazie na innym miejscu (${stored[i].header.id})');
      if(jsonEncode(songToMap(stored[i])) != jsonEncode(songToMap(song)))
        throw StateError('$id: baza oddaje piosenkę inaczej niż YAML');
      final SongHeader? header = headersById[id];
      if(header == null || !_sameHeader(header, song.header))
        throw StateError('$id: nagłówek z bazy inny niż z YAML-a');
    }
  });

  static bool _sameHeader(SongHeader a, SongHeader b) =>
      a.id == b.id && a.title == b.title &&
      jsonEncode(a.performers) == jsonEncode(b.performers) &&
      jsonEncode(a.tags) == jsonEncode(b.tags) &&
      a.youtubeVideoId == b.youtubeVideoId &&
      a.hasChords == b.hasChords;

  /// Wersja zapisana w pliku bazy [path]. `null`, gdy pliku nie ma albo to
  /// nie baza śpiewnika (np. wskaźnik LFS bez pobranego pliku).
  static String? versionIn(String path) =>
      BundledDbFile.readVersion(path, infoTable: PublishedSongsDb.infoTable);

  /// Piosenki z pliku bazy [path] w kolejności śpiewnika: najpierw oficjalne,
  /// potem ukryte — tak, jak czyta je apka ([readPublishedSongs]).
  static Future<List<ParsedSong>> read(String path) => _withDb(path, _readAll);

  static Future<List<ParsedSong>> _readAll(PublishedSongsDb db) async => [
    for(final pool in const [SongPool.official, SongPool.hidden])
      ...await readPublishedSongs(db, pool),
  ];

  /// [read] na bazie z pliku [path], otwartej tylko do odczytu — przez
  /// [PublishedSongsDb], jak w apce.
  static Future<T> _withDb<T>(String path, Future<T> Function(PublishedSongsDb db) read) async {
    if(!File(path).existsSync()) throw FileSystemException('Nie ma pliku bazy śpiewnika', path);
    final PublishedSongsDb db = PublishedSongsDb(NativeDatabase.opened(sqlite3.open(path, mode: OpenMode.readOnly)));
    try {
      return await read(db);
    } finally {
      await db.close();
    }
  }

}

/// Klucze, które trzyma baza — te, które zapisuje [songToMap].
const Set<String> _storedKeys = {
  SongKeys.PARAM_TITLE,
  SongKeys.PARAM_HID_TITLES,
  SongKeys.PARAM_ORIGINS,
  SongKeys.PARAM_TEXT_AUTHORS,
  SongKeys.PARAM_COMPOSERS,
  SongKeys.PARAM_PERFORMERS,
  SongKeys.PARAM_REL_DATE,
  SongKeys.PARAM_SHOW_REL_DATE_MONTH,
  SongKeys.PARAM_SHOW_REL_DATE_DAY,
  SongKeys.PARAM_YT_VIDEO_ID,
  SongKeys.PARAM_CONTRIB_REFS,
  SongKeys.PARAM_CONTRIBUTOR_DATA,
  SongKeys.PARAM_TAGS,
  SongKeys.PARAM_REFREN,
  SongKeys.PARAM_PARTS,
};

/// Co z mapy piosenki [song] (z YAML-a) zginęłoby albo zmieniło się w bazie,
/// której zapis piosenki to [stored] (`songToMap`). `null` — nic. Baza trzyma
/// tylko to, co zna parser, więc bez tego nowe pole (albo literówka w kluczu)
/// po cichu znikałoby ze śpiewnika.
///
/// Klucz spoza [_storedKeys] to zawsze błąd. Głębiej brak klucza w [stored]
/// jest w porządku, gdy w [song] nie było pod nim nic (`null`, `false`, pusta
/// lista albo mapa) — tak zapis pomija wartości domyślne.
String? songMapLoss(Map song, Map stored){
  for(final key in song.keys)
    if(!_storedKeys.contains(key)) return 'klucz „$key” nie trafiłby do bazy (nieznany)';
  return _loss(song, stored, '');
}

String? _loss(Object? value, Object? stored, String path){
  switch(value){
    case Map():
      if(stored is! Map) return '„$path” zmieniłoby się w bazie: ${_json(value)} → ${_json(stored)}';
      for(final MapEntry e in value.entries){
        final String key = path.isEmpty? '${e.key}': '$path.${e.key}';
        if(!stored.containsKey(e.key)){
          if(_isEmpty(e.value)) continue;
          return 'pole „$key” nie trafiłoby do bazy: ${_json(e.value)}';
        }
        if(_loss(e.value, stored[e.key], key) case final loss?) return loss;
      }
      return null;
    case List():
      if(stored is! List || stored.length != value.length)
        return '„$path” zmieniłoby się w bazie: ${_json(value)} → ${_json(stored)}';
      for(int i=0; i<value.length; i++)
        if(_loss(value[i], stored[i], '$path[$i]') case final loss?) return loss;
      return null;
    case null:
      return null;
    default:
      return value == stored? null: '„$path” zmieniłoby się w bazie: ${_json(value)} → ${_json(stored)}';
  }
}

bool _isEmpty(Object? value) =>
    value == null || value == false || (value is List && value.isEmpty) || (value is Map && value.isEmpty);

String _json(Object? value){
  try {
    return jsonEncode(value);
  } on Object {
    return '$value';
  }
}

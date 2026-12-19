import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:sqlite3/sqlite3.dart';

import '../../../comm_classes/bundled_db/bundled_db_file.dart';
import '../../../values/people/contributor_ref.dart';
import '../../../values/people/email.dart';
import '../../song.dart';
import '../../song_map_keys.dart';
import '../../db/song_search_index.dart';
import '../db/published_songs_db.dart';
import 'published_songs_yaml.dart';

/// Plik bazy śpiewnika na dysku: budowanie z YAML-i (generator) i odczyt
/// (narzędzia, testy). Apka i strona otwierają ten sam plik z assetów przez
/// `DriftPublishedSongStore`.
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
  /// - baza zgubiłaby albo zmieniła coś z pliku piosenki albo adres osoby
  ///   dodającej nie jest w postaci [normalizedEmail] ([SongFileError]);
  /// - piosenka odczytana z gotowej bazy nie jest tą z YAML-a ([StateError]).
  static Future<void> build(PublishedSongsYaml yaml, String path) async {
    final List<(Song, int)> songs = [];
    for(final pool in [yaml.official, yaml.hidden])
      for(final (i, (id, song)) in pool.indexed){
        final Song parsed;
        try {
          parsed = Song.fromMap(id, song);
        } on Object catch(e){
          throw FormatException('$id: nie da się odczytać piosenki ($e)');
        }
        if(publishedSongError(song, parsed) case final error?)
          throw SongFileError(PublishedSongsYaml.pathOf(id), error);
        songs.add((parsed, i));
      }

    final File file = File(path);
    if(file.existsSync()) file.deleteSync();
    file.parent.createSync(recursive: true);
    final PublishedSongsDb db = PublishedSongsDb(NativeDatabase(file));
    try {
      await db.batch((b) => insertPublishedSongs(b, db, songs));
      await optimizeSongSearchIndex(db.songTables);
    } finally {
      await db.close();
    }
    await _verify(path, [for(final (song, _) in songs) song]);
  }

  /// Każda piosenka z bazy (cała i sam nagłówek ze spisu), czytana tym samym
  /// kodem co w apce, równa się tej z YAML-a; porównanie po treści
  /// ([Song.sameAs]) — zapis oddaje wszystko, co wie parser.
  static Future<void> _verify(String path, List<Song> expected) => _withDb(path, (db) async {
    final List<Song> stored = await _readAll(db);
    final (:headers, :errors) = await db.readHeaders();
    if(errors.isNotEmpty)
      throw StateError('Nagłówki nie do odczytania: ${errors.join(', ')}');
    final Map<String, SongHeader> headersById = {for(final header in headers) header.id: header};
    if(stored.length != expected.length || headersById.length != expected.length)
      throw StateError('Baza ma ${stored.length} piosenek, a YAML-e ${expected.length}');
    for(final (i, song) in expected.indexed){
      final String id = song.header.id;
      if(stored[i].header.id != id)
        throw StateError('$id: w bazie na innym miejscu (${stored[i].header.id})');
      if(!stored[i].sameAs(song))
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
  /// potem ukryte — tak, jak czyta je apka ([PublishedSongsDb.readSongs]).
  static Future<List<Song>> read(String path) => _withDb(path, _readAll);

  /// Jedna piosenka [id] z pliku bazy [path] (tylko do odczytu); `null`, gdy
  /// jej nie ma.
  static Future<Song?> readSong(String path, String id) =>
      _withDb(path, (PublishedSongsDb db) => db.readSong(id));

  static Future<List<Song>> _readAll(PublishedSongsDb db) async => [
    for(final pool in const [SongPool.official, SongPool.hidden])
      ...await db.readSongs(pool),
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

/// Czemu piosenki [parsed], odczytanej z mapy [song] (po
/// [upgradeLegacySongMap]), nie wolno wpuścić do bazy; `null` — wolno.
/// Sprawdza to generator ([PublishedSongsDbFile.build]) i import do śpiewnika
/// (`PublishedSongsImport`) — ten, zanim cokolwiek zapisze.
String? publishedSongError(Map song, Song parsed) =>
    songMapLoss(song, parsed.toMap()) ?? contributorEmailError(parsed.content.contribRefs);

/// Co jest nie tak z adresami osób dodających [refs]; `null` — nic. Adres
/// musi być w postaci [normalizedEmail] i niepusty: baza zapisuje go
/// ujednoliconego (`songRows`) — inny wróciłby z bazy zmieniony. Poprawić
/// trzeba plik piosenki.
String? contributorEmailError(List<ContributorRef> refs){
  for(final (i, ref) in refs.indexed)
    if(ref.emailRef case final email? when email.isEmpty || email != normalizedEmail(email))
      return 'pole „${SongKeys.PARAM_CONTRIB_REFS}[$i].${ContributorRef.PARAM_EMAIL_REF}”: ${switch(normalizedEmail(email)){
        '' => 'pusty adres — zamiast niego null',
        final normalized => 'adres ${jsonEncode(email)} powinien być zapisany jako ${jsonEncode(normalized)}',
      }}';
  return null;
}

/// Klucze, które trzyma baza — te, które zapisuje [Song.toMap], poza
/// pierwowzorem poprawki: ten jest tylko w piosenkach własnych.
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
  // W bazie: `SongFormats`.
  SongKeys.PARAM_FORMAT,
  SongKeys.PARAM_REFREN,
  SongKeys.PARAM_PARTS,
};

/// Co z mapy piosenki [song] (z YAML-a) zginęłoby albo zmieniło się w bazie,
/// której zapis piosenki to [stored] (`Song.toMap`). `null` — nic. Baza trzyma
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

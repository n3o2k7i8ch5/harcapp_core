import 'dart:async';
import 'dart:convert';

import 'package:harcapp_core/comm_classes/text_utils.dart';

import '../song.dart';
import '../song_search_fields.dart';
import 'own_song_store.dart';

/// Gdzie leżą własne piosenki użytkownika w wersji plikowej. Dostarcza je
/// apka — rdzeń nie wie, czy to plik, czy coś innego.
abstract class TmpOwnSongsFileStorage{
  /// Kody własnych piosenek: id → kod (mapa piosenki w JSON, jak
  /// `Song.toMap`). Także tych, których nie da się odczytać — store odkłada
  /// je na bok.
  Future<Map<String, String>> readAll();
  /// Zapisuje wszystkie kody naraz.
  Future<void> writeAll(Map<String, String> codes);
}

/// [OwnSongStore] w pamięci, czytany i zapisywany w całości przez
/// [TmpOwnSongsFileStorage]. Tymczasowy: zastąpi go baza własnych piosenek
/// na wspólnym schemacie piosenek.
class TmpFileOwnSongStore implements OwnSongStore{

  final TmpOwnSongsFileStorage _storage;

  TmpFileOwnSongStore(this._storage);

  /// Odczytane piosenki, po id.
  Map<String, Song> _songs = {};
  /// Nagłówki [_songs], alfabetycznie po tytule.
  List<SongHeader> _headers = [];
  /// Kod każdej piosenki z [_songs] tak, jak leży w pliku — piosenka, której
  /// nikt nie zmienił, wraca do pliku bez zmian.
  Map<String, String> _codes = {};

  /// Piosenki, których nie dało się odczytać. Nie ma ich w spisie, ale
  /// wracają do [TmpOwnSongsFileStorage] przy każdym zapisie — inaczej pierwszy
  /// zapis innej piosenki skasowałby je na zawsze.
  Map<String, String> _brokenCodes = {};

  /// Pola do szukania, liczone przy pierwszym szukaniu; nieaktualne
  /// wypadają przy zapisie, usunięciu i ponownym [load].
  final Map<String, SongSearchFields> _searchFields = {};

  final StreamController<Set<String>> _changes = StreamController.broadcast();

  /// Koniec ostatniej operacji na pliku. [load], [saveAll] i [delete] idą
  /// po kolei: każda bierze stan po poprzedniej, więc nakładające się wywołania
  /// nie gubią zapisów. Błąd jednej nie blokuje następnych.
  Future<void> _queue = Future.value();

  Future<T> _serialized<T>(Future<T> Function() action){
    final Future<T> next = _queue.then((_) => action());
    _queue = next.then((_){}, onError: (_, _){});
    return next;
  }

  @override
  Stream<Set<String>> get changes => _changes.stream;

  @override
  List<String> get errors => List.unmodifiable(_brokenCodes.keys);

  @override
  Future<void> load() => _serialized(() async {
    final Map<String, String> stored = await _storage.readAll();
    final Map<String, Song> songs = {};
    final Map<String, String> codes = {}, broken = {};
    for(final MapEntry(key: id, value: code) in stored.entries){
      try {
        checkOwnSongId(id);
        songs[id] = Song.fromMap(id, jsonDecode(code) as Map);
        codes[id] = code;
      } on Object {
        broken[id] = code;
      }
    }
    // Podmiana na końcu, bez `await` po drodze.
    _songs = songs;
    _codes = codes;
    _brokenCodes = broken;
    _searchFields.clear();
    _sortHeaders();
  });

  void _sortHeaders() => _headers = [for(final song in _songs.values) song.header]
    ..sort((a, b) => compareText(a.title, b.title));

  @override
  Future<void> close() => _changes.close();

  @override
  List<SongHeader> headers(SongPool pool) => pool.isOwn? List.unmodifiable(_headers): const [];

  @override
  SongHeader? header(String id) => _songs[id]?.header;

  @override
  Future<Song?> song(String id) async => _songs[id];

  @override
  Future<List<Song>> songs(SongPool pool) async => [
    if(pool.isOwn)
      for(final header in _headers) _songs[header.id]!,
  ];

  @override
  Future<Map<String, SongSearchMatch>> search(String words, {
    required Set<SongPool> pools,
    required Set<String> registeredEmails,
  }) async {
    if(words.isEmpty || !pools.contains(SongPool.own)) return {};
    final Map<String, SongSearchMatch> result = {};
    for(final header in _headers){
      final SongSearchFields fields = _searchFields[header.id] ??=
          SongSearchFields.of(_songs[header.id]!);
      if(fields.match(words, registeredEmails: registeredEmails) case final match?)
        result[header.id] = match;
    }
    return result;
  }

  @override
  Future<void> save(Song song) => saveAll([song]);

  @override
  Future<void> saveAll(Iterable<Song> songs) async {
    final List<Song> saved = songs.toList();
    if(saved.isEmpty) return;
    // Złe id przerywa, zanim cokolwiek się zmieni.
    for(final song in saved) checkOwnSongId(song.id);
    return _serialized(() => _saveAll(saved));
  }

  Future<void> _saveAll(List<Song> saved) async {
    final Map<String, String> codes = {
      ..._codes,
      for(final song in saved) song.id: jsonEncode(song.toMap()),
    };
    final Map<String, String> broken = {..._brokenCodes}
      ..removeWhere((id, _) => codes.containsKey(id));
    // Najpierw plik: nieudany zapis nie zmienia niczego w pamięci.
    await _storage.writeAll({...broken, ...codes});
    for(final song in saved){
      _songs[song.id] = song;
      _searchFields.remove(song.id);
    }
    _codes = codes;
    _brokenCodes = broken;
    _sortHeaders();
    _changes.add({for(final song in saved) song.id});
  }

  @override
  Future<bool> delete(String id) => _serialized(() async {
    if(!_songs.containsKey(id)) return false;
    final Map<String, String> codes = {..._codes}..remove(id);
    // Najpierw plik: nieudany zapis nie zmienia niczego w pamięci.
    await _storage.writeAll({..._brokenCodes, ...codes});
    _songs.remove(id);
    _codes = codes;
    _searchFields.remove(id);
    _sortHeaders();
    _changes.add({id});
    return true;
  });

}

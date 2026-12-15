import 'dart:convert';

import 'package:harcapp_core/comm_classes/text_utils.dart';

import '../song_content.dart';
import '../song_header.dart';
import '../song_pool.dart';
import '../song_text.dart';
import 'own_songs_store.dart';

/// Gdzie leżą własne piosenki użytkownika w wersji plikowej. Dostarcza je
/// apka — rdzeń nie wie, czy to plik, czy coś innego.
abstract class OwnSongsFileStorage{
  /// Kody własnych piosenek: id → kod (jak `SongRepository.code`). Także
  /// tych, których nie da się odczytać — store odkłada je na bok.
  Future<Map<String, String>> readAll();
  /// Zapisuje wszystkie kody naraz.
  Future<void> writeAll(Map<String, String> codes);
}

/// Własne piosenki użytkownika w pamięci, czytane i zapisywane w całości
/// przez [OwnSongsFileStorage]. W MR3 zastąpi go store na osobnej bazie SQLite.
class FileOwnSongsStore extends OwnSongsStore{

  final OwnSongsFileStorage _storage;

  FileOwnSongsStore(this._storage);

  List<SongHeader> _headers = [];
  final Map<String, SongHeader> _byId = {};
  final Map<String, String> _codes = {};

  /// Piosenki, których nie dało się odczytać. Nie ma ich w spisie, ale
  /// wracają do [OwnSongsFileStorage] przy każdym zapisie — inaczej pierwszy
  /// zapis innej piosenki skasowałby je na zawsze.
  final Map<String, String> _brokenCodes = {};

  final Map<String, String> _searchableText = {};

  List<String> _errors = const [];

  @override
  List<String> get errors => List.unmodifiable(_errors);

  /// Czyta piosenki od nowa. Do końca odczytu poprzedni spis zostaje —
  /// przy odświeżaniu nikt nie zobaczy pustego.
  @override
  Future<void> open() async {
    final Map<String, String> stored = await _storage.readAll();
    final List<SongHeader> headers = [];
    final Map<String, String> codes = {}, broken = {};
    final List<String> errors = [];
    for(final MapEntry(key: id, value: code) in stored.entries){
      try {
        checkOwnId(id);
        headers.add(SongHeader.fromSongMap(id, SongPool.own, jsonDecode(code)));
        codes[id] = code;
      } on Object {
        broken[id] = code;
        errors.add(id);
      }
    }
    _headers = headers;
    _sort();
    _byId..clear()..addEntries(headers.map((h) => MapEntry(h.id, h)));
    _codes..clear()..addAll(codes);
    _brokenCodes..clear()..addAll(broken);
    _searchableText.clear();
    _errors = errors;
  }

  @override
  Future<void> close() async {}

  /// Id własnej piosenki nie może mieć przedrostka śpiewnika — inaczej
  /// zasłoniłaby piosenkę śpiewnika o tym samym id.
  static void checkOwnId(String id){
    if(SongPool.ofId(id) != SongPool.own)
      throw ArgumentError.value(id, 'id', 'Id własnej piosenki z przedrostkiem śpiewnika');
  }

  void _sort() => _headers.sort((a, b) => compareText(a.title, b.title));

  @override
  List<SongHeader> get headers => List.unmodifiable(_headers);

  @override
  SongHeader? header(String id) => _byId[id];

  @override
  Future<String?> code(String id) async => _codes[id];

  @override
  Future<SongContent?> content(String id) async {
    final String? raw = _codes[id];
    if(raw == null) return null;
    return SongContent.fromSongMap(jsonDecode(raw));
  }

  @override
  Future<Map<String, String>> allCodes() async => {
    for(final h in _headers) h.id: _codes[h.id]!,
  };

  @override
  Future<Set<String>> idsWithText(String searchablePhrase) async {
    final Set<String> result = {};
    for(final h in _headers){
      final String? raw = _codes[h.id];
      if(raw == null) continue;
      final String text = _searchableText[h.id] ??= searchableString(SongText.fromSongMap(jsonDecode(raw)).text);
      if(text.contains(searchablePhrase)) result.add(h.id);
    }
    return result;
  }

  @override
  Future<List<SongHeader>> saveAll(Map<String, String> codes) async {
    // Najpierw wszystkie nagłówki — zły kod albo id przerywa, zanim cokolwiek
    // się zmieni.
    codes.keys.forEach(checkOwnId);
    final List<SongHeader> saved = [
      for(final MapEntry(key: id, value: code) in codes.entries)
        SongHeader.fromSongMap(id, SongPool.own, jsonDecode(code)),
    ];

    for(final header in saved){
      _codes[header.id] = codes[header.id]!;
      _brokenCodes.remove(header.id);
      _headers.removeWhere((s) => s.id == header.id);
      _headers.add(header);
      _byId[header.id] = header;
      _searchableText.remove(header.id);
    }
    _sort();
    await _write();
    return saved;
  }

  @override
  Future<bool> delete(String id) async {
    if(_codes.remove(id) == null) return false;
    _headers.removeWhere((s) => s.id == id);
    _byId.remove(id);
    _searchableText.remove(id);
    await _write();
    return true;
  }

  Future<void> _write() => _storage.writeAll({..._brokenCodes, ..._codes});

}

import 'dart:convert';

import 'package:harcapp_core/comm_classes/text_utils.dart';

import '../song_text.dart';
import 'song_header.dart';
import 'tmp_own_song_store.dart';

export 'tmp_own_song_store.dart';

/// Własne piosenki użytkownika w pamięci, czytane i zapisywane w całości
/// przez [TmpOwnSongStore]. Część [SongRepository] od własnych piosenek.
///
/// Tymczasowe — zniknie, gdy własne piosenki przejdą do bazy (MR3).
class TmpOwnSongs{

  final TmpOwnSongStore _store;

  TmpOwnSongs(this._store);

  List<SongHeader> _headers = [];
  final Map<String, SongHeader> _byId = {};
  final Map<String, String> _codes = {};

  /// Piosenki, których nie dało się odczytać. Nie ma ich w spisie, ale
  /// wracają do [TmpOwnSongStore] przy każdym zapisie — inaczej pierwszy
  /// zapis innej piosenki skasowałby je na zawsze.
  final Map<String, String> _brokenCodes = {};

  final Map<String, String> _searchableText = {};

  /// Id piosenek, których nie dało się odczytać przy [load].
  List<String> errors = const [];

  Future<void> load() async {
    _codes.clear();
    _brokenCodes.clear();
    _searchableText.clear();
    _headers = [];
    final List<String> errors = [];
    final Map<String, String> codes = await _store.readAll();
    for(final MapEntry(key: id, value: code) in codes.entries){
      try {
        checkId(id);
        _headers.add(SongHeader.fromSongMap(id, SongPool.own, jsonDecode(code)));
        _codes[id] = code;
      } on Object {
        _brokenCodes[id] = code;
        errors.add(id);
      }
    }
    this.errors = errors;
    _sort();
    _byId..clear()..addEntries(_headers.map((h) => MapEntry(h.id, h)));
  }

  /// Id własnej piosenki nie może mieć przedrostka śpiewnika — inaczej
  /// zasłoniłaby piosenkę śpiewnika o tym samym id.
  static void checkId(String id){
    if(SongPool.ofId(id) != SongPool.own)
      throw ArgumentError.value(id, 'id', 'Id własnej piosenki z przedrostkiem śpiewnika');
  }

  void _sort() => _headers.sort((a, b) => compareText(a.title, b.title));

  List<SongHeader> get headers => List.unmodifiable(_headers);

  SongHeader? header(String id) => _byId[id];

  String? code(String id) => _codes[id];

  /// Kody w kolejności [headers].
  Map<String, String> get codes => {for(final h in _headers) h.id: _codes[h.id]!};

  bool hasText(String id, String searchablePhrase){
    final String? code = _codes[id];
    if(code == null) return false;
    final String text = _searchableText[id] ??= searchableString(SongContent.fromSongMap(jsonDecode(code)).text);
    return text.contains(searchablePhrase);
  }

  Future<List<SongHeader>> saveAll(Map<String, String> codes) async {
    // Najpierw wszystkie nagłówki — zły kod albo id przerywa, zanim cokolwiek
    // się zmieni.
    codes.keys.forEach(checkId);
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

  Future<bool> delete(String id) async {
    if(_codes.remove(id) == null) return false;
    _headers.removeWhere((s) => s.id == id);
    _byId.remove(id);
    _searchableText.remove(id);
    await _write();
    return true;
  }

  Future<void> _write() => _store.writeAll({..._brokenCodes, ..._codes});

}

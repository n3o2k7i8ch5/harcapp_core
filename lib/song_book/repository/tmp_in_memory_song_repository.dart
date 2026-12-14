import 'dart:convert';

import 'package:harcapp_core/comm_classes/text_utils.dart';

import '../song_text.dart';
import 'tmp_own_song_store.dart';
import 'tmp_song_book_data.dart';
import 'song_repository.dart';

export 'tmp_own_song_store.dart';
export 'tmp_song_book_data.dart';
export 'song_repository.dart';

/// [SongRepository] trzymający cały śpiewnik w pamięci: piosenki śpiewnika
/// z [TmpSongBookData] i własne z [TmpOwnSongStore].
///
/// Tymczasowe — zniknie po przejściu śpiewnika na bazę.
class TmpInMemorySongRepository implements SongRepository{

  final Future<TmpSongBookData> Function() _loadBook;
  final TmpOwnSongStore _ownStore;

  TmpInMemorySongRepository({
    required Future<TmpSongBookData> Function() loadBook,
    TmpOwnSongStore ownStore = const TmpNoOwnSongStore(),
  }): _loadBook = loadBook, _ownStore = ownStore;

  /// Repozytorium z gotowych danych — wygodne w testach.
  factory TmpInMemorySongRepository.fromData(TmpSongBookData data, {TmpOwnSongStore ownStore = const TmpNoOwnSongStore()}) =>
      TmpInMemorySongRepository(loadBook: () async => data, ownStore: ownStore);

  List<SongHeader> _official = [];
  List<SongHeader> _conf = [];
  List<SongHeader> _own = [];
  final Map<String, SongHeader> _byId = {};
  final Map<String, String> _bookCodes = {};
  final Map<String, String> _ownCodes = {};

  /// Własne piosenki, których nie dało się odczytać. Nie ma ich w spisie,
  /// ale wracają do [TmpOwnSongStore] przy każdym zapisie — inaczej pierwszy
  /// zapis innej piosenki skasowałby je na zawsze.
  final Map<String, String> _brokenOwnCodes = {};

  /// Słowa piosenek po `searchableString`: śpiewnika z [TmpSongBookData] (gdy
  /// policzone), reszta przy pierwszym szukaniu.
  final Map<String, String> _searchableText = {};

  List<String> _errors = [];
  @override
  List<String> get errors => List.unmodifiable(_errors);

  @override
  Future<void> open() async {
    final TmpSongBookData book = await _loadBook();
    _official = book.official;
    _conf = book.conf;
    _bookCodes..clear()..addAll(book.codes);
    _searchableText..clear()..addAll(book.searchableTexts);
    _errors = [...book.errors];

    _ownCodes.clear();
    _brokenOwnCodes.clear();
    _own = [];
    final Map<String, String> ownCodes = await _ownStore.readAll();
    for(final MapEntry(key: id, value: code) in ownCodes.entries){
      try {
        _checkOwnId(id);
        _own.add(SongHeader.fromSongMap(id, SongPool.own, jsonDecode(code)));
        _ownCodes[id] = code;
      } on Object {
        _brokenOwnCodes[id] = code;
        _errors.add(id);
      }
    }
    _sortOwn();

    _byId.clear();
    for(final header in [..._official, ..._conf, ..._own])
      _byId[header.id] = header;
  }

  /// Id własnej piosenki nie może mieć przedrostka śpiewnika — inaczej
  /// zasłoniłaby piosenkę śpiewnika o tym samym id.
  static void _checkOwnId(String id){
    if(SongPool.ofId(id) != SongPool.own)
      throw ArgumentError.value(id, 'id', 'Id własnej piosenki z przedrostkiem śpiewnika');
  }

  void _sortOwn() => _own.sort((a, b) => compareText(a.title, b.title));

  @override
  List<SongHeader> headers(SongPool pool) => switch(pool){
    SongPool.official => List.unmodifiable(_official),
    SongPool.conf => List.unmodifiable(_conf),
    SongPool.own => List.unmodifiable(_own),
  };

  @override
  SongHeader? header(String id) => _byId[id];

  String? _codeNow(String id) => _bookCodes[id]??_ownCodes[id];

  @override
  Future<String?> code(String id) async => _codeNow(id);

  @override
  Future<SongContent?> content(String id) async {
    final String? songCode = _codeNow(id);
    if(songCode == null) return null;
    return SongContent.fromSongMap(jsonDecode(songCode));
  }

  String? _searchableTextOf(String id){
    final String? cached = _searchableText[id];
    if(cached != null) return cached;
    final String? songCode = _codeNow(id);
    if(songCode == null) return null;
    return _searchableText[id] = searchableString(SongContent.fromSongMap(jsonDecode(songCode)).text);
  }

  /// Ile szukanie po słowach może zająć wątek, zanim go odda. Całość to
  /// `contains` po ok. 2,6 tys. tekstów — ok. 5 ms na komputerze, na
  /// telefonie więcej niż klatka; w kawałkach nie zacina przewijania.
  static const Duration searchSlice = Duration(milliseconds: 4);

  @override
  Future<Set<String>> idsWithText(String searchablePhrase, {Set<SongPool>? pools}) async {
    final List<SongHeader> songs = [
      for(final pool in pools??SongPool.values) ...headers(pool),
    ];
    final Set<String> result = {};
    final Stopwatch sw = Stopwatch()..start();
    // Płaska pętla z klamrami — patrz [TmpSongBookData.parseInSlices].
    for(final SongHeader header in songs){
      if(_searchableTextOf(header.id)?.contains(searchablePhrase)??false)
        result.add(header.id);
      if(sw.elapsed >= searchSlice){
        await Future<void>.delayed(Duration.zero);
        sw.reset();
      }
    }
    return result;
  }

  @override
  Future<SongHeader> saveOwn(String id, String code) async =>
      (await saveOwnAll({id: code})).single;

  @override
  Future<List<SongHeader>> saveOwnAll(Map<String, String> codes) async {
    // Najpierw wszystkie nagłówki — zły kod albo id przerywa, zanim cokolwiek
    // się zmieni.
    codes.keys.forEach(_checkOwnId);
    final List<SongHeader> saved = [
      for(final MapEntry(key: id, value: code) in codes.entries)
        SongHeader.fromSongMap(id, SongPool.own, jsonDecode(code)),
    ];

    for(final header in saved){
      _ownCodes[header.id] = codes[header.id]!;
      _brokenOwnCodes.remove(header.id);
      _own.removeWhere((s) => s.id == header.id);
      _own.add(header);
      _byId[header.id] = header;
      _searchableText.remove(header.id);
    }
    _sortOwn();
    await _writeOwn();
    return saved;
  }

  @override
  Future<bool> deleteOwn(String id) async {
    if(_ownCodes.remove(id) == null) return false;
    _own.removeWhere((s) => s.id == id);
    _byId.remove(id);
    _searchableText.remove(id);
    await _writeOwn();
    return true;
  }

  Future<void> _writeOwn() => _ownStore.writeAll({..._brokenOwnCodes, ..._ownCodes});

}

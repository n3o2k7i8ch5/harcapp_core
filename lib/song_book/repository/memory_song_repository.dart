import 'dart:convert';

import 'package:harcapp_core/comm_classes/text_utils.dart';

import '../song_text.dart';
import 'song_repository.dart';

export 'song_repository.dart';

/// Gdzie leżą własne piosenki użytkownika. Dostarcza je apka — rdzeń nie
/// wie, czy to plik, czy coś innego.
abstract class OwnSongStore{
  /// Kody własnych piosenek: id → kod (jak [SongRepository.code]).
  Future<Map<String, String>> readAll();
  /// Zapisuje wszystkie kody naraz.
  Future<void> writeAll(Map<String, String> codes);
}

/// Brak własnych piosenek (np. strona WWW).
class NoOwnSongStore implements OwnSongStore{
  const NoOwnSongStore();
  @override
  Future<Map<String, String>> readAll() async => {};
  @override
  Future<void> writeAll(Map<String, String> codes) async {}
}

/// Piosenki śpiewnika odczytane z pliku `.hrcpsng`: opisy w kolejności
/// śpiewnika i kody. Same dane — można je zbudować w osobnym wątku
/// ([parse]) i przekazać do [MemorySongRepository].
class SongBookData{

  final List<SongSummary> official;
  final List<SongSummary> conf;
  final Map<String, String> codes;

  /// Słowa piosenek po [searchableString] — liczone razem z resztą
  /// (zwykle w osobnym wątku), żeby pierwsze szukanie nie czekało.
  final Map<String, String> searchableTexts;

  /// Id piosenek, których nie dało się odczytać.
  final List<String> errors;

  const SongBookData(this.official, this.conf, this.codes, {this.searchableTexts = const {}, this.errors = const []});

  static const SongBookData empty = SongBookData([], [], {});

  /// Odczytuje plik `.hrcpsng` (`{"official": {id: {"song": …, "index": n}},
  /// "conf": {…}}`).
  static SongBookData parse(String hrcpsng){
    final _SongBookDataBuilder builder = _SongBookDataBuilder(hrcpsng);
    for(final entry in builder.entries) builder.add(entry);
    return builder.build();
  }

  /// [parse], który co [slice] oddaje wątek — na webie nie ma osobnego
  /// wątku, a odczyt całego śpiewnika w jednym kawałku zamraża stronę.
  static Future<SongBookData> parseInSlices(String hrcpsng, {Duration slice = const Duration(milliseconds: 12)}) async {
    await Future<void>.delayed(Duration.zero);
    final _SongBookDataBuilder builder = _SongBookDataBuilder(hrcpsng);
    final Stopwatch sw = Stopwatch()..start();
    // Płaska pętla z klamrami: DDC (web w trybie debug) przerywa `for-in`
    // bez klamer z `await` w środku po pierwszym obrocie.
    for(final entry in builder.entries){
      builder.add(entry);
      if(sw.elapsed >= slice){
        await Future<void>.delayed(Duration.zero);
        sw.reset();
      }
    }
    return builder.build();
  }

}

class _SongBookDataBuilder{

  final List<(SongPool, String, dynamic)> entries;

  _SongBookDataBuilder(String hrcpsng): entries = _entriesOf(jsonDecode(hrcpsng));

  static List<(SongPool, String, dynamic)> _entriesOf(Map json) => [
    for(final (key, pool) in const [('official', SongPool.official), ('conf', SongPool.conf)])
      for(final MapEntry entry in ((json[key]??{}) as Map).entries)
        (pool, entry.key as String, entry.value),
  ];

  final Map<SongPool, List<(int, SongSummary)>> _indexed = {SongPool.official: [], SongPool.conf: []};
  final Map<String, String> _codes = {};
  final Map<String, String> _searchableTexts = {};
  final List<String> _errors = [];

  void add((SongPool, String, dynamic) entry){
    final (pool, id, value) = entry;
    try {
      final Map songMap = value['song'];
      _indexed[pool]!.add((value['index'] as int? ?? 0, SongSummary.fromSongMap(id, pool, songMap)));
      _codes[id] = jsonEncode(songMap);
      _searchableTexts[id] = searchableString(songTextOf(songMap).text);
    } on Object {
      _errors.add(id);
    }
  }

  List<SongSummary> _sorted(SongPool pool){
    final List<(int, SongSummary)> indexed = _indexed[pool]!;
    indexed.sort((a, b) => a.$1.compareTo(b.$1));
    return [for(final (_, summary) in indexed) summary];
  }

  SongBookData build() => SongBookData(
    _sorted(SongPool.official),
    _sorted(SongPool.conf),
    _codes,
    searchableTexts: _searchableTexts,
    errors: _errors,
  );

}

/// [SongRepository] trzymający cały śpiewnik w pamięci — kody piosenek
/// z pliku `.hrcpsng` i własne piosenki z [OwnSongStore].
class MemorySongRepository implements SongRepository{

  final Future<SongBookData> Function() _loadBook;
  final OwnSongStore _ownStore;

  MemorySongRepository({
    required Future<SongBookData> Function() loadBook,
    OwnSongStore ownStore = const NoOwnSongStore(),
  }): _loadBook = loadBook, _ownStore = ownStore;

  /// Repozytorium z gotowych danych — wygodne w testach.
  factory MemorySongRepository.fromData(SongBookData data, {OwnSongStore ownStore = const NoOwnSongStore()}) =>
      MemorySongRepository(loadBook: () async => data, ownStore: ownStore);

  List<SongSummary> _official = [];
  List<SongSummary> _conf = [];
  List<SongSummary> _own = [];
  final Map<String, SongSummary> _byId = {};
  final Map<String, String> _bookCodes = {};
  final Map<String, String> _ownCodes = {};

  /// Słowa piosenek po `searchableString` — śpiewnika z [SongBookData],
  /// własnych liczone przy pierwszym szukaniu.
  final Map<String, String> _searchableText = {};

  /// Id piosenek, których nie dało się odczytać.
  List<String> errors = [];

  bool _isOpen = false;
  @override
  bool get isOpen => _isOpen;

  @override
  Future<void> open() async {
    final SongBookData book = await _loadBook();
    _official = book.official;
    _conf = book.conf;
    _bookCodes..clear()..addAll(book.codes);
    _searchableText..clear()..addAll(book.searchableTexts);
    errors = [...book.errors];

    _ownCodes..clear();
    _own = [];
    final Map<String, String> ownCodes = await _ownStore.readAll();
    for(final MapEntry(key: id, value: code) in ownCodes.entries){
      try {
        _own.add(SongSummary.fromSongMap(id, SongPool.own, jsonDecode(code)));
        _ownCodes[id] = code;
      } on Object {
        errors.add(id);
      }
    }
    _sortOwn();

    _byId.clear();
    for(final summary in [..._official, ..._conf, ..._own])
      _byId[summary.id] = summary;
    _isOpen = true;
  }

  void _sortOwn() => _own.sort((a, b) => compareText(a.title, b.title));

  @override
  List<SongSummary> summaries(SongPool pool) => switch(pool){
    SongPool.official => List.unmodifiable(_official),
    SongPool.conf => List.unmodifiable(_conf),
    SongPool.own => List.unmodifiable(_own),
  };

  @override
  SongSummary? summary(String id) => _byId[id];

  @override
  Future<String?> code(String id) async => _bookCodes[id]??_ownCodes[id];

  String? _searchableTextOf(String id){
    final String? cached = _searchableText[id];
    if(cached != null) return cached;
    final String? songCode = _bookCodes[id]??_ownCodes[id];
    if(songCode == null) return null;
    return _searchableText[id] = searchableString(songTextOf(jsonDecode(songCode)).text);
  }

  @override
  Future<Set<String>> idsWithText(String searchablePhrase, {Set<SongPool>? pools}) async {
    final Set<String> result = {};
    for(final pool in pools??SongPool.values)
      for(final summary in summaries(pool))
        if(_searchableTextOf(summary.id)?.contains(searchablePhrase)??false)
          result.add(summary.id);
    return result;
  }

  @override
  Future<SongSummary> saveOwn(String id, String code) async {
    final SongSummary summary = SongSummary.fromSongMap(id, SongPool.own, jsonDecode(code));
    _ownCodes[id] = code;
    _own.removeWhere((s) => s.id == id);
    _own.add(summary);
    _sortOwn();
    _byId[id] = summary;
    _searchableText.remove(id);
    await _ownStore.writeAll(Map.of(_ownCodes));
    return summary;
  }

  @override
  Future<bool> deleteOwn(String id) async {
    if(_ownCodes.remove(id) == null) return false;
    _own.removeWhere((s) => s.id == id);
    _byId.remove(id);
    _searchableText.remove(id);
    await _ownStore.writeAll(Map.of(_ownCodes));
    return true;
  }

}

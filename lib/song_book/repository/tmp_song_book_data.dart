import 'dart:convert';

import 'package:harcapp_core/comm_classes/text_utils.dart';

import '../song_text.dart';
import 'song_header.dart';

/// Piosenki śpiewnika odczytane z pliku `.hrcpsng`: nagłówki w kolejności
/// śpiewnika, kody i (opcjonalnie) słowa do szukania. Same dane — można je
/// zbudować w osobnym wątku ([parse]) i przekazać do repozytorium.
///
/// Tymczasowe — zniknie po przejściu śpiewnika na bazę.
class TmpSongBookData{

  final List<SongHeader> official;
  final List<SongHeader> conf;
  final Map<String, String> codes;

  /// Słowa piosenek po [searchableString], policzone z góry (zwykle w osobnym
  /// wątku), żeby pierwsze szukanie nie czekało. Puste, gdy nie liczone.
  final Map<String, String> searchableTexts;

  /// Id piosenek, których nie dało się odczytać.
  final List<String> errors;

  const TmpSongBookData(this.official, this.conf, this.codes, {this.searchableTexts = const {}, this.errors = const []});

  static const TmpSongBookData empty = TmpSongBookData([], [], {});

  /// Odczytuje plik `.hrcpsng` (`{"official": {id: {"song": …, "index": n}},
  /// "conf": {…}}`). [withSearchableTexts] — czy liczyć [searchableTexts].
  static TmpSongBookData parse(String hrcpsng, {bool withSearchableTexts = true}){
    final _Builder builder = _Builder(hrcpsng, withSearchableTexts);
    for(final entry in builder.entries) builder.add(entry);
    return builder.build();
  }

  /// [parse], który co [slice] oddaje wątek — na webie nie ma osobnego
  /// wątku, a odczyt całego śpiewnika w jednym kawałku zamraża stronę.
  static Future<TmpSongBookData> parseInSlices(String hrcpsng, {
    bool withSearchableTexts = true,
    Duration slice = const Duration(milliseconds: 12),
  }) async {
    await Future<void>.delayed(Duration.zero);
    final _Builder builder = _Builder(hrcpsng, withSearchableTexts);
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

typedef _Entry = (SongPool pool, String id, dynamic value);

class _Builder{

  final bool withSearchableTexts;
  final List<_Entry> entries;

  _Builder(String hrcpsng, this.withSearchableTexts): entries = _entriesOf(jsonDecode(hrcpsng));

  static List<_Entry> _entriesOf(Map json) => [
    for(final (key, pool) in const [('official', SongPool.official), ('conf', SongPool.conf)])
      for(final MapEntry entry in ((json[key]??{}) as Map).entries)
        (pool, entry.key as String, entry.value),
  ];

  final Map<SongPool, List<(int, SongHeader)>> _indexed = {SongPool.official: [], SongPool.conf: []};
  final Map<String, String> _codes = {};
  final Map<String, String> _searchableTexts = {};
  final List<String> _errors = [];

  void add(_Entry entry){
    final (pool, id, value) = entry;
    try {
      final Map songMap = value['song'];
      final SongContent content = SongContent.fromSongMap(songMap);
      _indexed[pool]!.add((value['index'] as int? ?? 0, SongHeader.fromSongMap(id, pool, songMap, hasChords: content.hasChords)));
      _codes[id] = jsonEncode(songMap);
      if(withSearchableTexts) _searchableTexts[id] = searchableString(content.text);
    } on Object {
      _errors.add(id);
    }
  }

  List<SongHeader> _sorted(SongPool pool){
    final List<(int, SongHeader)> indexed = _indexed[pool]!;
    indexed.sort((a, b) => a.$1.compareTo(b.$1));
    return [for(final (_, header) in indexed) header];
  }

  TmpSongBookData build() => TmpSongBookData(
    _sorted(SongPool.official),
    _sorted(SongPool.conf),
    _codes,
    searchableTexts: _searchableTexts,
    errors: _errors,
  );

}

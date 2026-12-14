import 'dart:convert';

import 'package:drift/drift.dart';

import '../../comm_classes/text_utils.dart';
import '../song_core.dart';
import '../song_text.dart';
import 'song_db.dart';
import 'song_header.dart';

/// Wiersze bazy z pliku `.hrcpsng` śpiewnika (`{"official": {id: {"song": …,
/// "index": n}}, "conf": {…}}`). Same dane — można je policzyć w osobnym
/// wątku ([parse]) i wgrać do bazy w jednej transakcji.
class PublishedSongRows{

  final List<SongsCompanion> songs;

  /// Id piosenek, których nie dało się odczytać.
  final List<String> errors;

  const PublishedSongRows(this.songs, this.errors);

  static PublishedSongRows parse(String hrcpsng){
    final _Builder builder = _Builder(hrcpsng);
    for(final entry in builder.entries) builder.add(entry);
    return builder.build();
  }

  /// [parse], który co [slice] oddaje wątek — na webie nie ma osobnego
  /// wątku, a odczyt całego śpiewnika w jednym kawałku zamraża stronę.
  static Future<PublishedSongRows> parseInSlices(String hrcpsng, {
    Duration slice = const Duration(milliseconds: 12),
  }) async {
    await Future<void>.delayed(Duration.zero);
    final _Builder builder = _Builder(hrcpsng);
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

  /// Mapa piosenki bez części i refrenu — z niej [SongHeader.fromSongMap].
  static Map headerMapOf(Map songMap) => {
    for(final MapEntry e in songMap.entries)
      if(e.key != SongCore.PARAM_PARTS && e.key != SongCore.PARAM_REFREN) e.key: e.value,
  };

}

typedef _Entry = (SongPool pool, String id, dynamic value);

class _Builder{

  final List<_Entry> entries;

  _Builder(String hrcpsng): entries = _entriesOf(jsonDecode(hrcpsng));

  static List<_Entry> _entriesOf(Map json) => [
    for(final (key, pool) in const [('official', SongPool.official), ('conf', SongPool.hidden)])
      for(final MapEntry entry in ((json[key]??{}) as Map).entries)
        (pool, entry.key as String, entry.value),
  ];

  final Map<SongPool, List<(int, SongsCompanion)>> _indexed = {SongPool.official: [], SongPool.hidden: []};
  final List<String> _errors = [];

  void add(_Entry entry){
    final (pool, id, value) = entry;
    try {
      final Map songMap = value['song'];
      final SongContent content = SongContent.fromSongMap(songMap);
      // Sprawdza, że to piosenka (np. ma tytuł) — tak samo jak spis po wgraniu.
      SongHeader.fromSongMap(id, pool, songMap, hasChords: content.hasChords);
      _indexed[pool]!.add((value['index'] as int? ?? 0, SongsCompanion.insert(
        id: id,
        pool: pool,
        position: 0,
        headerMap: jsonEncode(PublishedSongRows.headerMapOf(songMap)),
        hasChords: content.hasChords,
        code: jsonEncode(songMap),
        searchText: searchableString(content.text),
      )));
    } on Object {
      _errors.add(id);
    }
  }

  PublishedSongRows build(){
    final List<SongsCompanion> rows = [];
    for(final pool in [SongPool.official, SongPool.hidden]){
      final List<(int, SongsCompanion)> indexed = _indexed[pool]!;
      indexed.sort((a, b) => a.$1.compareTo(b.$1));
      for(int i=0; i<indexed.length; i++)
        rows.add(indexed[i].$2.copyWith(position: Value(i)));
    }
    return PublishedSongRows(rows, _errors);
  }

}

import 'dart:convert';

import '../hrcpsng_sections.dart';
import '../song_pool.dart';

/// Piosenka z pliku śpiewnika: pula, id i mapa piosenki (jak w `.hrcpsng`,
/// bez id). [song] nie jest sprawdzana — to robi ten, kto ją czyta.
typedef PublishedSongEntry = ({SongPool pool, String id, Object? song});

/// Piosenki z pliku `.hrcpsng` śpiewnika (generowanego z YAML-i —
/// [PublishedSongsYaml]): `{"official": {id: {"song": …, "index": n}},
/// "conf": {…}}`. Kolejność śpiewnika: najpierw oficjalne, potem niejawne,
/// w każdej puli po `index`.
///
/// Sam odczyt pliku — bez bazy i bez Fluttera: czyta go baza apki
/// (`PublishedSongRows`) i strona.
///
/// Rzuca [FormatException], gdy to nie obiekt JSON.
List<PublishedSongEntry> publishedSongEntriesOf(String hrcpsng){
  final Object? json = jsonDecode(hrcpsng);
  if(json is! Map) throw const FormatException('Plik śpiewnika nie jest obiektem JSON');
  return [
    for(final (section, pool) in const [(kHrcpsngOfficialSection, SongPool.official), (kHrcpsngHiddenSection, SongPool.conf)])
      ..._sectionOf(json[section], pool),
  ];
}

List<PublishedSongEntry> _sectionOf(Object? section, SongPool pool){
  if(section is! Map) return const [];
  final List<(int, PublishedSongEntry)> indexed = [
    for(final MapEntry(:key, :value) in section.entries)
      (
        value is Map? (value['index'] as int? ?? 0): 0,
        (pool: pool, id: key as String, song: value is Map? value['song']: null),
      ),
  ];
  // `sort` w Dart nie jest stabilny — przy tym samym `index` decyduje id.
  indexed.sort((a, b) => a.$1 != b.$1? a.$1.compareTo(b.$1): a.$2.id.compareTo(b.$2.id));
  return [for(final (_, entry) in indexed) entry];
}

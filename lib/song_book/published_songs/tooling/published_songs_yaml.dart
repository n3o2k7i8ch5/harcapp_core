import 'dart:convert';
import 'dart:io';

import 'package:yaml/yaml.dart';

import '../../../comm_classes/text_utils.dart';
import '../../legacy_song_map.dart';
import '../../song_pool.dart';

/// Piosenka z pliku YAML: id i mapa piosenki (jak w `.hrcpsng`, bez id).
typedef YamlSong = (String id, Map<String, Object?> song);

/// Śpiewnik w gicie: jeden plik YAML na piosenkę, w dwóch folderach —
/// [officialDir] i [hiddenDir] (ukryte). Kolejność śpiewnika nie jest nigdzie
/// zapisana: liczy się z tytułu ([compareSongTitles]).
///
/// Z YAML-i powstaje [dbFile] — plik bazy, który apka i strona czytają —
/// i [versionFile], po którym apka poznaje, że ma podmienić swoją kopię bazy
/// (`PublishedSongsDbFile`). Oba generowane, nie do ręcznej edycji. Plik bazy
/// jest w git LFS.
///
/// Bez Fluttera: korzysta z tego też narzędzie (`tool/published_songs.dart`).
class PublishedSongsYaml{

  static const String officialDir = 'songs/official';
  static const String hiddenDir = 'songs/hidden';
  static const String dbFile = 'assets/songs/published_songs.db';
  static const String versionFile = 'assets/songs/published_songs.version';

  static const String yamlExtension = '.yaml';

  /// Pole z id piosenki w pliku YAML. Nazwa pliku to tylko [fileNameOf] —
  /// id może mieć znaki, których w nazwie pliku być nie może.
  static const String idKey = 'id';

  /// Nazwa pliku piosenki: id ze znakami spoza `A–Z a–z 0–9 _ @ ! . -`
  /// zamienionymi na `_`.
  static String fileNameOf(String id) =>
      '${id.replaceAll(RegExp(r'[^A-Za-z0-9_@!.\-]'), '_')}$yamlExtension';

  /// Ścieżka pliku piosenki (względem korzenia): folder puli z przedrostka id
  /// i [fileNameOf].
  static String pathOf(String id) => switch(SongPool.ofId(id)){
    SongPool.official => '$officialDir/${fileNameOf(id)}',
    SongPool.hidden => '$hiddenDir/${fileNameOf(id)}',
    SongPool.own => throw ArgumentError.value(id, 'id', 'bez przedrostka „o!_” albo „oc!_”'),
  };

  /// Kolejność śpiewnika: po tytule ([compareText]: polskie litery, bez
  /// interpunkcji), przy tym samym tytule — po id.
  static int compareSongTitles(YamlSong a, YamlSong b){
    final int byTitle = compareText(a.$2['title'] as String, b.$2['title'] as String);
    return byTitle != 0? byTitle: a.$1.compareTo(b.$1);
  }

  /// Piosenki obu pul w kolejności śpiewnika.
  final List<YamlSong> official;
  final List<YamlSong> hidden;

  const PublishedSongsYaml(this.official, this.hidden);

  /// Czyta foldery [officialDir] i [hiddenDir] w [root]. Rzuca [SongFileError]
  /// przy pierwszym złym pliku: śpiewnik z dziurą nie powinien wyjść do apki.
  /// Pilnuje też tego, co inaczej wyszłoby dopiero przy wgrywaniu do bazy:
  /// id z przedrostkiem innej puli niż folder i to samo id w obu folderach.
  static PublishedSongsYaml read(String root){
    final Map<String, String> pathById = {};
    return PublishedSongsYaml(
      _readDir(Directory('$root/$officialDir'), SongPool.official, pathById),
      _readDir(Directory('$root/$hiddenDir'), SongPool.hidden, pathById),
    );
  }

  static List<YamlSong> _readDir(Directory dir, SongPool pool, Map<String, String> pathById){
    if(!dir.existsSync()) return [];
    final List<File> files = dir.listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith(PublishedSongsYaml.yamlExtension))
        .toList();
    final List<YamlSong> songs = [];
    for(final File file in files){
      final String name = file.uri.pathSegments.last;
      final YamlSong read;
      try {
        read = songFromYaml(file.readAsStringSync());
      } on Object catch(e){
        throw SongFileError(file.path, '$e');
      }
      final String id = read.$1;
      final Map<String, Object?> song = Map<String, Object?>.from(upgradeLegacySongMap(read.$2));
      if(PublishedSongsYaml.fileNameOf(id) != name)
        throw SongFileError(file.path, 'nazwa pliku powinna być ${PublishedSongsYaml.fileNameOf(id)} (z id „$id”)');
      if(SongPool.ofId(id) != pool)
        throw SongFileError(file.path, 'id „$id” nie pasuje do folderu: ${_prefixHint(pool)}');
      if(song['title'] is! String)
        throw SongFileError(file.path, 'brak tytułu');
      final String? other = pathById[id];
      if(other != null)
        throw SongFileError(file.path, 'to samo id co w $other');
      pathById[id] = file.path;
      songs.add((id, song));
    }
    songs.sort(PublishedSongsYaml.compareSongTitles);
    return songs;
  }

  static String _prefixHint(SongPool pool) => switch(pool){
    SongPool.official => 'w $officialDir id zaczyna się od „o!_”',
    SongPool.hidden => 'w $hiddenDir id zaczyna się od „oc!_”',
    SongPool.own => throw ArgumentError.value(pool),
  };

}

class SongFileError implements Exception{
  final String path;
  final String message;
  const SongFileError(this.path, this.message);
  @override
  String toString() => '$path: $message';
}

/// Piosenka z treści pliku YAML. Rzuca, gdy to nie mapa z napisem pod
/// [PublishedSongsYaml.idKey].
YamlSong songFromYaml(String yaml){
  final Object? doc = _plain(loadYaml(yaml));
  if(doc is! Map<String, Object?>) throw const FormatException('to nie mapa');
  final Object? id = doc.remove(PublishedSongsYaml.idKey);
  if(id is! String || id.isEmpty) throw const FormatException('brak id');
  return (id, doc);
}

Object? _plain(Object? node) => switch(node){
  YamlMap() => <String, Object?>{
    for(final MapEntry e in node.entries) e.key.toString(): _plain(e.value),
  },
  YamlList() => <Object?>[for(final v in node) _plain(v)],
  _ => node,
};

/// Plik YAML piosenki: najpierw id, potem pola mapy w jej kolejności. Teksty
/// wielolinijkowe jako bloki `|` — czyta się je jak w śpiewniku.
String songToYaml(String id, Map song){
  final StringBuffer out = StringBuffer();
  _writeMapBody(out, {PublishedSongsYaml.idKey: id, ...song}, 0);
  return out.toString();
}

void _writeMapBody(StringBuffer out, Map map, int indent){
  final String pad = ' ' * indent;
  for(final MapEntry entry in map.entries){
    out.write('$pad${_key(entry.key.toString())}:');
    _writeValue(out, entry.value, indent);
  }
}

/// Wartość po `klucz:` (albo po `-`): w tej samej linii albo w kolejnych,
/// wciętych o 2 względem [indent].
void _writeValue(StringBuffer out, Object? value, int indent){
  final String pad = ' ' * (indent + 2);
  switch(value){
    case Map() when value.isNotEmpty:
      out.write('\n');
      _writeMapBody(out, value, indent + 2);
    case List() when value.isNotEmpty:
      out.write('\n');
      for(final Object? item in value){
        if(item is Map && item.isNotEmpty){
          // `- klucz: …` — pierwszy klucz w linii myślnika, reszta pod nim.
          final StringBuffer body = StringBuffer();
          _writeMapBody(body, item, indent + 4);
          out.write('$pad- ${body.toString().substring(indent + 4)}');
        } else {
          out.write('$pad-');
          _writeValue(out, item, indent + 2);
        }
      }
    case String() when _blockable(value):
      out.write(' ${_blockHeader(value)}\n');
      final List<String> lines = value.split('\n');
      // Ostatni znak nowej linii mówi nagłówek bloku; kolejne (`|+`) to
      // puste linie bloku.
      if(value.endsWith('\n')) lines.removeLast();
      for(final String line in lines)
        out.write(line.isEmpty? '\n': '$pad$line\n');
    default:
      out.write(' ${_scalar(value)}\n');
  }
}

String _key(String key) => RegExp(r'^[A-Za-z_][A-Za-z0-9_]*$').hasMatch(key)? key: jsonEncode(key);

/// Napis, który przeżyje blok `|` bez zmian: wielolinijkowy, bez znaków
/// sterujących i bez linii z samych spacji (blok by je zgubił).
bool _blockable(String s) =>
    s.contains('\n') && s.trim().isNotEmpty &&
    !RegExp(r'[\x00-\x08\x0B-\x1F\x7F\u0085  ﻿]').hasMatch(s) &&
    !s.split('\n').any((line) => line.isNotEmpty && line.trim().isEmpty);

String _blockHeader(String s){
  final String firstLine = s.split('\n').firstWhere((l) => l.isNotEmpty, orElse: () => '');
  final String indentIndicator = firstLine.startsWith(' ')? '2': '';
  int trailing = 0;
  while(trailing < s.length && s[s.length - 1 - trailing] == '\n') trailing++;
  final String chomp = trailing == 0? '-': trailing == 1? '': '+';
  return '|$indentIndicator$chomp';
}

String _scalar(Object? value){
  if(value is String) return _plainSafe(value)? value: jsonEncode(value);
  if(value is Map) return '{}';
  if(value is List) return '[]';
  return jsonEncode(value); // null, bool, liczby
}

/// Napis, który YAML przeczyta jako ten sam napis bez cudzysłowu.
bool _plainSafe(String s){
  if(s.isEmpty || s.trim() != s) return false;
  if(!RegExp(r'^[\p{L}\p{N}(]', unicode: true).hasMatch(s)) return false;
  if(RegExp(r'[:#\n\r\t\[\]{}`]').hasMatch(s)) return false;
  if(RegExp(r'^[-+]?(\.?[0-9]|\.inf|\.nan)', caseSensitive: false).hasMatch(s)) return false;
  const Set<String> reserved = {'true', 'false', 'null', 'yes', 'no', 'on', 'off', 'y', 'n', '~'};
  if(reserved.contains(s.toLowerCase())) return false;
  return !RegExp(r'[^\x20-\x7E -퟿-�]').hasMatch(s);
}

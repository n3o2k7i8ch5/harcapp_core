// Bez Fluttera i bez `dart:io`: korzystają z tego narzędzie śpiewnika
// (`PublishedSongsYaml`), plik piosenek (`HrcpsngFile`) i strona.

import 'dart:convert';

import 'package:yaml/yaml.dart';

import '../comm_classes/text_utils.dart';
import 'song_map_keys.dart';

/// Piosenka z pliku YAML: id i mapa piosenki (jak `Song.toMap`, bez id).
typedef YamlSong = (String id, Map<String, Object?> song);

/// Pole z id piosenki w pliku YAML. Nazwa pliku to tylko [songYamlFileName] —
/// id może mieć znaki, których w nazwie pliku być nie może.
const String kSongIdKey = 'id';

const String kSongYamlExtension = '.yaml';

/// Nazwa pliku piosenki: id ze znakami spoza `A–Z a–z 0–9 _ @ ! . -`
/// zamienionymi na `_`.
String songYamlFileName(String id) =>
    '${id.replaceAll(RegExp(r'[^A-Za-z0-9_@!.\-]'), '_')}$kSongYamlExtension';

/// Kolejność śpiewnika: po tytule ([compareText]: polskie litery, bez
/// interpunkcji), przy tym samym tytule — po id. Piosenka bez tytułu idzie
/// jak z pustym.
int compareSongTitles(YamlSong a, YamlSong b){
  final int byTitle = compareText(_titleOf(a), _titleOf(b));
  return byTitle != 0? byTitle: a.$1.compareTo(b.$1);
}

String _titleOf(YamlSong song) => switch(song.$2['title']){
  final String title => title,
  _ => '',
};

/// Piosenka z treści pliku YAML. Rzuca, gdy to nie mapa z napisem pod
/// [kSongIdKey] albo nie ma pola [SongKeys.PARAM_FORMAT] — YAML piosenki
/// zawsze mówi, w jakim jest formacie (`songs/FORMATS.md`); domyślny format
/// jest tylko dla zapisu sprzed formatów.
YamlSong songFromYaml(String yaml){
  final Object? doc = _plain(loadYaml(yaml));
  if(doc is! Map<String, Object?>) throw const FormatException('songFromYaml: to nie mapa');
  final Object? id = doc.remove(kSongIdKey);
  if(id is! String || id.isEmpty) throw const FormatException('songFromYaml: brak pola $kSongIdKey');
  if(!doc.containsKey(SongKeys.PARAM_FORMAT)) throw FormatException('songFromYaml: $id: brak pola ${SongKeys.PARAM_FORMAT}');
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
  _writeMapBody(out, {kSongIdKey: id, ...song}, 0);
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

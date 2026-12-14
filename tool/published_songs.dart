// Śpiewnik: pliki YAML (songs/official, songs/hidden) → plik dla apki i strony.
//
//   dart run tool/published_songs.dart build            YAML → assets/songs/published_songs.hrcpsng (+ .version)
//   dart run tool/published_songs.dart import X.hrcpsng YAML z piosenek pliku (nowe i podmiany po id), potem build
//   dart run tool/published_songs.dart check            czy plik dla apki zgadza się z YAML-ami
//
// Odpalane z korzenia harcapp_core.

import 'dart:convert';
import 'dart:io';

import 'package:harcapp_core/song_book/hrcpsng_sections.dart';
import 'package:harcapp_core/song_book/song_pool.dart';
import 'package:harcapp_core/song_book/source/published_songs_yaml.dart';

void main(List<String> args){
  if(args.isEmpty){
    stderr.writeln('Użycie: dart run tool/published_songs.dart build | check | import <plik.hrcpsng>...');
    exit(64);
  }
  try {
    switch(args.first){
      case 'build': _build();
      case 'check': _check();
      case 'import':
        if(args.length < 2) throw const _Stop('Podaj plik(i) .hrcpsng.');
        for(final path in args.skip(1)) _import(path);
        _build();
      default: throw _Stop('Nieznane polecenie: ${args.first}');
    }
  } on _Stop catch(e){
    stderr.writeln(e.message);
    exit(1);
  } on SongFileError catch(e){
    stderr.writeln('Zły plik piosenki — $e');
    exit(1);
  }
}

class _Stop implements Exception{
  final String message;
  const _Stop(this.message);
}

String _generated(){
  final PublishedSongsYaml book = PublishedSongsYaml.read('.');
  stdout.writeln('Piosenki: ${book.official.length} oficjalnych, ${book.hidden.length} ukrytych.');
  return book.toHrcpsng();
}

void _build(){
  final String hrcpsng = _generated();
  File(PublishedSongsYaml.assetFile).writeAsStringSync(hrcpsng);
  File(PublishedSongsYaml.versionFile).writeAsStringSync('${PublishedSongsYaml.versionOf(hrcpsng)}\n');
  stdout.writeln('Zapisano ${PublishedSongsYaml.assetFile}.');
}

void _check(){
  final String hrcpsng = _generated();
  final File asset = File(PublishedSongsYaml.assetFile);
  final File version = File(PublishedSongsYaml.versionFile);
  if(!asset.existsSync() || asset.readAsStringSync() != hrcpsng ||
     !version.existsSync() || version.readAsStringSync().trim() != PublishedSongsYaml.versionOf(hrcpsng))
    throw const _Stop('Plik dla apki nie zgadza się z YAML-ami — odpal: dart run tool/published_songs.dart build');
  stdout.writeln('Zgadza się.');
}

void _import(String path){
  final Map json = jsonDecode(File(path).readAsStringSync());
  int added = 0, replaced = 0;
  // Folder wyznacza przedrostek id, nie sekcja pliku — tak jak przy imporcie
  // piosenek w apce i na stronie.
  for(final String section in kHrcpsngSections){
    final Map pool = (json[section]??{}) as Map;
    for(final MapEntry entry in pool.entries){
      final String id = entry.key as String;
      final String dir = switch(SongPool.ofId(id)){
        SongPool.official => PublishedSongsYaml.officialDir,
        SongPool.hidden => PublishedSongsYaml.hiddenDir,
        SongPool.own => throw _Stop('$path: id „$id” bez przedrostka „o!_” albo „oc!_”.'),
      };
      final Map song = (entry.value as Map)['song'] as Map;
      Directory(dir).createSync(recursive: true);
      final File file = File('$dir/${PublishedSongsYaml.fileNameOf(id)}');
      file.existsSync()? replaced++: added++;
      file.writeAsStringSync(songToYaml(id, song));
    }
  }
  stdout.writeln('$path: $added nowych, $replaced podmienionych.');
}

// Śpiewnik: pliki YAML (songs/official, songs/hidden) → plik bazy dla apki i strony.
//
//   dart run tool/published_songs.dart build            YAML → assets/songs/published_songs.db (+ .version), gdy coś się zmieniło
//   dart run tool/published_songs.dart import X.hrcpsng YAML z piosenek pliku (nowe i podmiany po id), potem build
//   dart run tool/published_songs.dart check            czy plik bazy zgadza się z YAML-ami
//
// Odpalane z korzenia harcapp_core. Plik bazy jest w git LFS (`git lfs install`).

import 'dart:convert';
import 'dart:io';

import 'package:harcapp_core/song_book/hrcpsng_sections.dart';
import 'package:harcapp_core/song_book/song_pool.dart';
import 'package:harcapp_core/song_book/published_songs/tooling/published_songs_db_file.dart';
import 'package:harcapp_core/song_book/published_songs/tooling/published_songs_yaml.dart';

Future<void> main(List<String> args) async {
  if(args.isEmpty){
    stderr.writeln('Użycie: dart run tool/published_songs.dart build | check | import <plik.hrcpsng>...');
    exit(64);
  }
  try {
    switch(args.first){
      case 'build': await _build();
      case 'check': _check();
      case 'import':
        if(args.length < 2) throw const _Stop('Podaj plik(i) .hrcpsng.');
        for(final path in args.skip(1)) _import(path);
        await _build();
      default: throw _Stop('Nieznane polecenie: ${args.first}');
    }
  } on _Stop catch(e){
    stderr.writeln(e.message);
    exit(1);
  } on SongFileError catch(e){
    stderr.writeln('Zły plik piosenki — $e');
    exit(1);
  } on FormatException catch(e){
    stderr.writeln('Zła piosenka — ${e.message}');
    exit(1);
  }
}

class _Stop implements Exception{
  final String message;
  const _Stop(this.message);
}

PublishedSongsYaml _read(){
  final PublishedSongsYaml yaml = PublishedSongsYaml.read('.');
  stdout.writeln('Piosenki: ${yaml.official.length} oficjalnych, ${yaml.hidden.length} ukrytych.');
  return yaml;
}

/// Czy plik bazy i plik wersji mają wersję [version].
bool _upToDate(String version){
  final File versionFile = File(PublishedSongsYaml.versionFile);
  return PublishedSongsDbFile.versionIn(PublishedSongsYaml.dbFile) == version &&
      versionFile.existsSync() && versionFile.readAsStringSync().trim() == version;
}

/// Bez zmian w piosenkach plik bazy zostaje nietknięty — każdy zapis to nowy
/// obiekt w LFS.
Future<void> _build() async {
  final PublishedSongsYaml yaml = _read();
  final String version = PublishedSongsDbFile.versionOf(yaml);
  if(_upToDate(version)){
    stdout.writeln('Bez zmian.');
    return;
  }
  await PublishedSongsDbFile.build(yaml, PublishedSongsYaml.dbFile);
  File(PublishedSongsYaml.versionFile).writeAsStringSync('$version\n');
  stdout.writeln('Zapisano ${PublishedSongsYaml.dbFile}.');
}

void _check(){
  final PublishedSongsYaml yaml = _read();
  if(!_upToDate(PublishedSongsDbFile.versionOf(yaml)))
    throw const _Stop('Plik bazy nie zgadza się z YAML-ami — odpal: dart run tool/published_songs.dart build');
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

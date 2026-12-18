// Śpiewnik: pliki YAML (songs/official, songs/hidden) → plik bazy dla apki i strony.
//
//   dart run tool/published_songs.dart build            YAML → assets/songs/published_songs.db (+ .version), gdy coś się zmieniło
//   dart run tool/published_songs.dart import X.hrcpsng YAML z piosenek pliku (nowe i podmiany po id), potem build;
//                                                        zamiast pliku — katalog z official/ i hidden/ (YAML-e)
//   dart run tool/published_songs.dart check            czy plik bazy zgadza się z YAML-ami
//
// Odpalane z korzenia harcapp_core. Plik bazy jest w git LFS (`git lfs install`).

import 'dart:io';

import 'package:harcapp_core/song_book/hrcpsng_file.dart';
import 'package:harcapp_core/song_book/published_songs/tooling/published_songs_db_file.dart';
import 'package:harcapp_core/song_book/published_songs/tooling/published_songs_import.dart';
import 'package:harcapp_core/song_book/published_songs/tooling/published_songs_yaml.dart';
import 'package:harcapp_core/song_book/song.dart';

Future<void> main(List<String> args) async {
  if(args.isEmpty){
    stderr.writeln('Użycie: dart run tool/published_songs.dart build | check | import <plik.hrcpsng | katalog>...');
    exit(64);
  }
  try {
    switch(args.first){
      case 'build': await _build();
      case 'check': await _check();
      case 'import':
        if(args.length < 2) throw const _Stop('Podaj plik(i) .hrcpsng albo katalog(i) z YAML-ami.');
        _import(args.skip(1).toList());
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
  } on HrcpsngImportError catch(e){
    stderr.writeln('Zły plik piosenek — ${e.message}');
    exit(1);
  } on HrcpsngDuplicateIdError catch(e){
    stderr.writeln('Zły plik piosenek — ${e.message}');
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

/// Bez zmian w zawartości bazy plik zostaje nietknięty — każdy zapis to nowy
/// obiekt w LFS.
Future<void> _build() async {
  if(!await PublishedSongsDbFile.update(_read())){
    stdout.writeln('Bez zmian.');
    return;
  }
  stdout.writeln('Zapisano ${PublishedSongsYaml.dbFile}.');
}

Future<void> _check() async {
  if(!await PublishedSongsDbFile.isUpToDate(_read()))
    throw const _Stop('Plik bazy nie zgadza się z YAML-ami — odpal: dart run tool/published_songs.dart build');
  stdout.writeln('Zgadza się.');
}

/// Najpierw czyta wszystkie [paths]: zły plik zatrzymuje import, zanim
/// cokolwiek trafi do śpiewnika.
void _import(List<String> paths){
  final List<(String, List<Song>)> files = [for(final path in paths) (path, PublishedSongsImport.read(path))];
  for(final (path, songs) in files){
    final (:added, :replaced) = PublishedSongsImport.write('.', songs);
    stdout.writeln('$path: $added nowych, $replaced podmienionych.');
  }
}

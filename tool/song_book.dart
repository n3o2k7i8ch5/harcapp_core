// Śpiewnik: pliki YAML (songs/official, songs/conf) → plik dla apki i strony.
//
//   dart run tool/song_book.dart build            YAML → assets/songs/all_songs.hrcpsng (+ .version)
//   dart run tool/song_book.dart import X.hrcpsng YAML z piosenek pliku (nowe i podmiany po id), potem build
//   dart run tool/song_book.dart check            czy plik dla apki zgadza się z YAML-ami
//
// Odpalane z korzenia harcapp_core.

import 'dart:convert';
import 'dart:io';

import 'package:harcapp_core/song_book/source/song_book_source.dart';

void main(List<String> args){
  if(args.isEmpty){
    stderr.writeln('Użycie: dart run tool/song_book.dart build | check | import <plik.hrcpsng>...');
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
  final SongBookFiles book = SongBookFiles.read('.');
  stdout.writeln('Piosenki: ${book.official.length} oficjalnych, ${book.conf.length} niejawnych.');
  return book.toHrcpsng();
}

void _build(){
  final String hrcpsng = _generated();
  File(SongBookSource.assetFile).writeAsStringSync(hrcpsng);
  File(SongBookSource.versionFile).writeAsStringSync('${SongBookFiles.versionOf(hrcpsng)}\n');
  stdout.writeln('Zapisano ${SongBookSource.assetFile}.');
}

void _check(){
  final String hrcpsng = _generated();
  final File asset = File(SongBookSource.assetFile);
  final File version = File(SongBookSource.versionFile);
  if(!asset.existsSync() || asset.readAsStringSync() != hrcpsng ||
     !version.existsSync() || version.readAsStringSync().trim() != SongBookFiles.versionOf(hrcpsng))
    throw const _Stop('Plik dla apki nie zgadza się z YAML-ami — odpal: dart run tool/song_book.dart build');
  stdout.writeln('Zgadza się.');
}

void _import(String path){
  final Map json = jsonDecode(File(path).readAsStringSync());
  int added = 0, replaced = 0;
  for(final (key, dir) in const [('official', SongBookSource.officialDir), ('conf', SongBookSource.confDir)]){
    final Map pool = (json[key]??{}) as Map;
    if(pool.isEmpty) continue;
    Directory(dir).createSync(recursive: true);
    for(final MapEntry entry in pool.entries){
      final String id = entry.key as String;
      final Map song = (entry.value as Map)['song'] as Map;
      final File file = File('$dir/${SongBookSource.fileNameOf(id)}');
      file.existsSync()? replaced++: added++;
      file.writeAsStringSync(songToYaml(id, song));
    }
  }
  stdout.writeln('$path: $added nowych, $replaced podmienionych.');
}

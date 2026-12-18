import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/song_book/hrcpsng_file.dart';
import 'package:harcapp_core/song_book/piosenkomat/piosenkomat_data.dart';
import 'package:harcapp_core/song_book/published_songs/tooling/published_songs_import.dart';
import 'package:harcapp_core/song_book/published_songs/tooling/published_songs_yaml.dart';
import 'package:harcapp_core/song_book/song.dart';
import 'package:harcapp_core/song_book/song_editor/song_draft.dart';

Map<String, Object?> _song(String title) =>
    (SongDraft.empty(id: 'x')..title = title).toMap();

void main(){

  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('published_songs_import_'));
  tearDown(() => tmp.deleteSync(recursive: true));

  String fileWith(List<int> bytes, {String name = 'new_songs.hrcpsng'}){
    final File file = File('${tmp.path}/$name')..writeAsBytesSync(bytes);
    return file.path;
  }

  String yamlOf(String id) => File('${tmp.path}/${PublishedSongsYaml.pathOf(id)}').readAsStringSync();

  test('zip: YAML-e w folderach puli, nowe i podmiany', (){
    File('${tmp.path}/${PublishedSongsYaml.pathOf('o!_barka')}')
      ..createSync(recursive: true)
      ..writeAsStringSync(songToYaml('o!_barka', _song('Barka stara')));
    final String path = fileWith(HrcpsngFile.encode([
      ('o!_barka', _song('Barka')),
      ('oc!_tajna', _song('Tajna')),
    ]));

    final result = PublishedSongsImport.write(tmp.path, PublishedSongsImport.read(path));
    expect(result, (added: 1, replaced: 1));
    expect(yamlOf('o!_barka'), songToYaml('o!_barka', _song('Barka')));
    expect(yamlOf('oc!_tajna'), songToYaml('oc!_tajna', _song('Tajna')));
  });

  test('stary JSON: tak samo', (){
    final String path = fileWith(utf8.encode(jsonEncode({
      'official': {'o!_barka': {'song': _song('Barka'), 'index': 0}},
      'conf': {'tajna': {'song': _song('Tajna'), 'index': 0}},
    })));
    PublishedSongsImport.write(tmp.path, PublishedSongsImport.read(path));
    expect(yamlOf('o!_barka'), songToYaml('o!_barka', _song('Barka')));
    expect(yamlOf('oc!_tajna'), songToYaml('oc!_tajna', _song('Tajna')));
  });

  test('katalog z YAML-ami', (){
    final Directory dir = Directory('${tmp.path}/new_songs');
    File('${dir.path}/official/barka.yaml')
      ..createSync(recursive: true)
      ..writeAsStringSync(songToYaml('o!_barka', _song('Barka')));
    File('${dir.path}/hidden/oc!_tajna.yaml')
      ..createSync(recursive: true)
      ..writeAsStringSync(songToYaml('oc!_tajna', _song('Tajna')));
    expect(PublishedSongsImport.read(dir.path).map((s) => s.id), ['o!_barka', 'oc!_tajna']);
  });

  test('ślad piosenkomatu (reviewed-* zamiast final-*) → cały plik odpada', (){
    final SongDraft draft = SongDraft.empty(id: 'o!_szkic')
      ..title = 'Szkic'
      ..piosenkomatData = const PiosenkomatData(threadId: 't1');
    final String path = fileWith(HrcpsngFile.encode([
      ('o!_barka', _song('Barka')),
      (draft.id, draft.toMap(withPiosenkomatData: true)),
    ]));
    expect(() => PublishedSongsImport.read(path),
        throwsA(isA<HrcpsngImportError>().having((e) => e.message, 'message', allOf(contains('o!_szkic'), contains('final-*')))));
  });

  test('zdublowane id → cały plik odpada', (){
    final Directory dir = Directory('${tmp.path}/new_songs');
    for(final (name, title) in [('barka', 'Barka'), ('barka_2', 'Barka 2')])
      File('${dir.path}/official/$name.yaml')
        ..createSync(recursive: true)
        ..writeAsStringSync(songToYaml('o!_barka', _song(title)));
    expect(() => PublishedSongsImport.read(dir.path),
        throwsA(isA<HrcpsngDuplicateIdError>().having((e) => e.ids, 'ids', ['o!_barka'])));
  });

  test('pole, którego generator by nie przyjął → cały plik odpada, nic nie zapisane', (){
    for(final (key, value) in [('perfomers', ['Literówka']), ('year', 1998), ('based_on_song_id', 'o!_inna')]){
      final String path = fileWith(HrcpsngFile.encode([
        ('o!_barka', _song('Barka')),
        ('o!_zla', {..._song('Zła'), key: value}),
      ]));
      expect(() => PublishedSongsImport.read(path),
          throwsA(isA<HrcpsngImportError>().having((e) => e.message, 'message', allOf(contains('o!_zla'), contains(key)))),
          reason: key);
    }
  });

  test('piosenka bez tytułu → cały plik odpada', (){
    final Directory dir = Directory('${tmp.path}/new_songs');
    File('${dir.path}/official/x.yaml')
      ..createSync(recursive: true)
      ..writeAsStringSync('id: o!_x\nformat:\n  name: column\n  version: 1\ntext: |-\n  Ala\n');
    expect(() => PublishedSongsImport.read(dir.path),
        throwsA(isA<HrcpsngImportError>().having((e) => e.message, 'message', contains('brak tytułu'))));
  });

  test('plik .yml w katalogu → błąd, nie „0 nowych”', (){
    final Directory dir = Directory('${tmp.path}/new_songs');
    File('${dir.path}/official/barka.yml')
      ..createSync(recursive: true)
      ..writeAsStringSync(songToYaml('o!_barka', _song('Barka')));
    expect(() => PublishedSongsImport.read(dir.path),
        throwsA(isA<HrcpsngImportError>().having((e) => e.message, 'message', contains('barka.yml'))));
  });

  test('nieistniejąca ścieżka → HrcpsngImportError, nie wyjątek systemu plików', (){
    expect(() => PublishedSongsImport.read('${tmp.path}/new_song'),
        throwsA(isA<HrcpsngImportError>().having((e) => e.message, 'message', contains('new_song'))));
  });

  test('podmiana po id: plik pod tą nazwą z inną piosenką → błąd przed zapisem', (){
    File('${tmp.path}/${PublishedSongsYaml.pathOf('o!_a_b')}')
      ..createSync(recursive: true)
      ..writeAsStringSync(songToYaml('o!_a_b', _song('Inna')));
    final List<Song> songs = [Song.fromMap('o!_nowa', _song('Nowa')), Song.fromMap('o!_a b', _song('A b'))];
    expect(() => PublishedSongsImport.write(tmp.path, songs),
        throwsA(isA<PublishedSongsImportConflict>().having((e) => e.message, 'message', allOf(contains('o!_a_b'), contains('o!_a b')))));
    expect(File('${tmp.path}/${PublishedSongsYaml.pathOf('o!_nowa')}').existsSync(), isFalse, reason: 'nic nie zapisane');
    expect(yamlOf('o!_a_b'), songToYaml('o!_a_b', _song('Inna')));
  });

  test('dwie piosenki do jednego pliku (także różnica wielkości liter) → błąd przed zapisem', (){
    for(final ids in [['o!_a b', 'o!_a_b'], ['o!_abc', 'o!_Abc']]){
      expect(() => PublishedSongsImport.write(tmp.path, [for(final id in ids) Song.fromMap(id, _song(id))]),
          throwsA(isA<PublishedSongsImportConflict>()), reason: '$ids');
      expect(Directory('${tmp.path}/${PublishedSongsYaml.officialDir}').existsSync(), isFalse);
    }
  });

  test('kilka plików: piosenki ze wszystkich, jeden zapis', (){
    final List<String> paths = [
      fileWith(HrcpsngFile.encode([('o!_barka', _song('Barka'))]), name: 'a.hrcpsng'),
      fileWith(HrcpsngFile.encode([('oc!_tajna', _song('Tajna'))]), name: 'b.hrcpsng'),
    ];
    expect(PublishedSongsImport.write(tmp.path, PublishedSongsImport.readAll(paths)), (added: 2, replaced: 0));
    expect(yamlOf('oc!_tajna'), songToYaml('oc!_tajna', _song('Tajna')));
  });

  test('kilka plików z tym samym id → konflikt z obiema ścieżkami, nic nie zapisane', (){
    final String a = fileWith(HrcpsngFile.encode([('o!_x', _song('X'))]), name: 'a.hrcpsng');
    final String b = fileWith(HrcpsngFile.encode([('o!_x', _song('X inna'))]), name: 'b.hrcpsng');
    expect(() => PublishedSongsImport.readAll([a, b]),
        throwsA(isA<PublishedSongsImportConflict>().having((e) => e.message, 'message', allOf(contains('o!_x'), contains(a), contains(b)))));
  });

  test('kilka plików, których piosenki trafiłyby do jednego pliku → nic nie zapisane', (){
    final List<String> paths = [
      fileWith(HrcpsngFile.encode([('o!_nowa', _song('Nowa')), ('o!_a b', _song('A b'))]), name: 'a.hrcpsng'),
      fileWith(HrcpsngFile.encode([('o!_a_b', _song('A_b'))]), name: 'b.hrcpsng'),
    ];
    expect(() => PublishedSongsImport.write(tmp.path, PublishedSongsImport.readAll(paths)),
        throwsA(isA<PublishedSongsImportConflict>()));
    expect(Directory('${tmp.path}/${PublishedSongsYaml.officialDir}').existsSync(), isFalse, reason: 'nic nie zapisane');
  });

}

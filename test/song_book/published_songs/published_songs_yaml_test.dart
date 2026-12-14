import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/song_book/published_songs/tooling/published_songs_db_file.dart';
import 'package:harcapp_core/song_book/published_songs/tooling/published_songs_yaml.dart';

void main(){

  final PublishedSongsYaml yaml = PublishedSongsYaml.read('.');

  test('plik bazy zgadza się z YAML-ami (inaczej: dart run tool/published_songs.dart build)', (){
    final String version = PublishedSongsDbFile.versionOf(yaml);
    expect(PublishedSongsDbFile.versionIn(PublishedSongsYaml.dbFile), version);
    expect(File(PublishedSongsYaml.versionFile).readAsStringSync().trim(), version);
  });

  test('każda piosenka przeżywa zapis do YAML i odczyt', (){
    for(final (id, song) in [...yaml.official, ...yaml.hidden]){
      final (readId, readSong) = songFromYaml(songToYaml(id, song));
      expect(readId, id);
      expect(jsonEncode(readSong), jsonEncode(song), reason: id);
    }
  });

  test('trudne napisy', (){
    final Map<String, Object?> song = {
      'title': 'true',
      'hid_titles': ['', ' spacja', 'a: b', '#tag', '- myślnik', '80 lat', 'null', '"cudzysłów"', 'ą@!'],
      'parts': [
        {'text': '  wcięta\nlinia', 'chords': 'a\n\n', 'shift': false},
        {'text': 'x\n   \ny', 'chords': '\n\na', 'shift': true},
        {'text': 'koniec\n', 'chords': 'tab\tw\nśrodku\r\n'},
        {'refren': 1},
      ],
      'empty_map': {},
      'nested': {'a': [1, 2.5, null], 'b': {'c': 'd'}},
    };
    final (id, read) = songFromYaml(songToYaml('o!_x/y?', song));
    expect(id, 'o!_x/y?');
    expect(jsonEncode(read), jsonEncode(song));
  });

  test('nazwa pliku z id', (){
    expect(PublishedSongsYaml.fileNameOf('o!_winda_do_nieba_/_capo_5@2_plus_1'), 'o!_winda_do_nieba___capo_5@2_plus_1.yaml');
    expect(PublishedSongsYaml.fileNameOf('o!_czy_tam?@michal_langowski'), 'o!_czy_tam_@michal_langowski.yaml');
  });

  test('kolejność z tytułu, przy tym samym tytule po id', (){
    final titles = yaml.official.map((e) => e.$2['title'] as String).toList();
    expect(titles.first, 'a C G F');
    final burza = [for(final (id, s) in yaml.official) if(s['title'] == 'Burza') id];
    expect(burza, [...burza]..sort());
  });

  group('read pilnuje plików', (){
    late Directory root;
    setUp(() => root = Directory.systemTemp.createTempSync('published_songs_'));
    tearDown(() => root.deleteSync(recursive: true));

    void write(String dir, String id) {
      Directory('${root.path}/$dir').createSync(recursive: true);
      File('${root.path}/$dir/${PublishedSongsYaml.fileNameOf(id)}')
          .writeAsStringSync(songToYaml(id, {'title': id}));
    }

    Matcher fileError(String fragment) =>
        throwsA(isA<SongFileError>().having((e) => e.message, 'message', contains(fragment)));

    test('poprawne foldery', (){
      write(PublishedSongsYaml.officialDir, 'o!_a');
      write(PublishedSongsYaml.hiddenDir, 'oc!_b');
      final read = PublishedSongsYaml.read(root.path);
      expect(read.official.single.$1, 'o!_a');
      expect(read.hidden.single.$1, 'oc!_b');
    });

    test('ukryta w folderze oficjalnych', (){
      write(PublishedSongsYaml.officialDir, 'oc!_b');
      expect(() => PublishedSongsYaml.read(root.path), fileError('nie pasuje do folderu'));
    });

    test('oficjalna w folderze ukrytych', (){
      write(PublishedSongsYaml.hiddenDir, 'o!_a');
      expect(() => PublishedSongsYaml.read(root.path), fileError('nie pasuje do folderu'));
    });

    test('id bez przedrostka', (){
      write(PublishedSongsYaml.officialDir, 'moja');
      expect(() => PublishedSongsYaml.read(root.path), fileError('nie pasuje do folderu'));
    });
  });

}

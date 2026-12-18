import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/song_book/published_songs/tooling/published_songs_db_file.dart';
import 'package:harcapp_core/song_book/published_songs/tooling/published_songs_yaml.dart';

void main(){

  final PublishedSongsYaml yaml = PublishedSongsYaml.read('.');

  test('plik bazy zgadza się z YAML-ami (inaczej: dart run tool/published_songs.dart build)', () async {
    expect(await PublishedSongsDbFile.isUpToDate(yaml), isTrue);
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
      File('${root.path}/$dir/${songYamlFileName(id)}')
          .writeAsStringSync(songToYaml(id, {'title': id, 'format': {'name': 'column', 'version': 1}}));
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

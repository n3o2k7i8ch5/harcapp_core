import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/song_book/piosenkomat/piosenkomat_data.dart';
import 'package:harcapp_core/song_book/piosenkomat/song_issue.dart';
import 'package:harcapp_core/song_book/published_songs/tooling/published_songs_yaml.dart';
import 'package:harcapp_core/song_book/song.dart';
import 'package:harcapp_core/song_book/song_editor/song_draft.dart';

void main(){

  /// Ścieżki plików YAML śpiewnika.
  final List<File> allFiles = <File>[
    for(final String dir in const [PublishedSongsYaml.officialDir, PublishedSongsYaml.hiddenDir])
      for(final File file in Directory(dir).listSync().whereType<File>())
        if(file.path.endsWith(kSongYamlExtension)) file,
  ]..sort((File a, File b) => a.path.compareTo(b.path));

  test('śpiewnik jest', () => expect(allFiles.length, greaterThan(2000)));

  test('próbka YAML śpiewnika → mapa / Song → YAML: bajt w bajt', (){
    final List<File> sample = <File>[
      for(final (int i, File file) in allFiles.indexed)
        if(i % 55 == 0 || file.path.endsWith('/o!_pastempomat.yaml')) file,
    ];
    for(final File file in sample){
      final String text = file.readAsStringSync();
      final (String id, Map<String, Object?> map) = songFromYaml(text);
      expect(songToYaml(id, map), text, reason: '${file.path} (mapa)');
      expect(songToYaml(id, Song.fromMap(id, map).toMap()), text, reason: '${file.path} (Song)');
    }
  });

  test('szkic ze śladem piosenkomatu przeżywa YAML', (){
    final SongDraft draft = SongDraft.empty(id: 'o!_szkic')
      ..title = 'Szkic'
      ..piosenkomatData = PiosenkomatData(
        threadId: 'watek-1',
        kind: SubmissionKind.correction,
        correctionMessage: 'Linia 1\nlinia 2: „cudzysłów”',
        reviewNote: 'Dzięki!',
        correctionTarget: 'oc!_stara',
        sentAt: DateTime.utc(2026, 12, 18, 10, 30),
        conversation: [PiosenkomatMessage('Hej,\n\nto ja', at: DateTime.utc(2026, 12, 18))],
        issues: [PiosenkomatIssue(SongIssue.userMessage, detail: 'a: b')],
        rejected: true,
      );
    final Map<String, Object?> map = draft.toMap(withPiosenkomatData: true);
    final (id, read) = songFromYaml(songToYaml(draft.id, map));
    expect(id, draft.id);
    expect(jsonEncode(read), jsonEncode(map));

    final SongDraft back = SongDraft.fromMap(id, read);
    expect(jsonEncode(back.toMap(withPiosenkomatData: true)), jsonEncode(map));
  });

  test('trudne napisy', (){
    final Map<String, Object?> song = {
      'title': 'true',
      'hid_titles': ['', ' spacja', 'a: b', '#tag', '- myślnik', '80 lat', 'null', '"cudzysłów"', 'ą@!'],
      'format': {'name': 'column', 'version': 1},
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
    expect(songYamlFileName('o!_winda_do_nieba_/_capo_5@2_plus_1'), 'o!_winda_do_nieba___capo_5@2_plus_1.yaml');
    expect(songYamlFileName('o!_czy_tam?@michal_langowski'), 'o!_czy_tam_@michal_langowski.yaml');
  });

  test('kolejność z tytułu, przy tym samym tytule po id; bez tytułu jak pusty', (){
    final List<YamlSong> songs = [
      ('o!_b', {'title': 'Burza'}),
      ('o!_a', {'title': 'Burza'}),
      ('o!_z', {}),
      ('o!_c', {'title': 'Ąkuku'}),
    ]..sort(compareSongTitles);
    expect([for(final (id, _) in songs) id], ['o!_z', 'o!_c', 'o!_a', 'o!_b']);
  });

}

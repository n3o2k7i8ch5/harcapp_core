import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/song_book/piosenkomat/piosenkomat_data.dart';
import 'package:harcapp_core/song_book/piosenkomat/song_issue.dart';
import 'package:harcapp_core/song_book/published_songs/tooling/published_songs_yaml.dart';
import 'package:harcapp_core/song_book/song.dart';
import 'package:harcapp_core/song_book/song_editor/song_draft.dart';
import 'package:harcapp_core/values/people/contributor_ref.dart';

/// Głębokie porównanie z zachowaniem kolejności kluczy w mapach — równe mapy
/// z tą samą kolejnością kluczy dają ten sam YAML bajt w bajt.
bool _deepEqualsOrdered(Object? a, Object? b){
  if(identical(a, b)) return true;
  if(a is Map<Object?, Object?> && b is Map<Object?, Object?>){
    if(a.length != b.length) return false;
    final Iterator<MapEntry<Object?, Object?>> ia = a.entries.iterator;
    final Iterator<MapEntry<Object?, Object?>> ib = b.entries.iterator;
    while(ia.moveNext() && ib.moveNext()){
      if(ia.current.key != ib.current.key) return false;
      if(!_deepEqualsOrdered(ia.current.value, ib.current.value)) return false;
    }
    return true;
  }
  if(a is List<Object?> && b is List<Object?>){
    if(a.length != b.length) return false;
    for(int i = 0; i < a.length; i++){
      if(!_deepEqualsOrdered(a[i], b[i])) return false;
    }
    return true;
  }
  return a == b;
}

/// Wszystko, co wie piosenka, niezależnie od [Song.toMap].
List<Object?> _songFingerprint(Song song){
  final Song(:SongHeader header, :SongContent content) = song;
  return <Object?>[
    header.id, header.title, header.performers, header.tags, header.youtubeVideoId, header.hasChords,
    content.body.refren, content.body.parts, content.parts, content.text, content.chords,
    content.hidTitles, content.origins, content.authors, content.composers,
    content.releaseDate, content.showRelDateMonth, content.showRelDateDay,
    <Object?>[for(final ContributorRef ref in content.contribRefs) <Object?>[ref.person?.toApiJsonMap(), ref.emailRef, ref.userKeyRef]],
    content.contributorData?.toJsonMap(),
    content.basedOnSongId,
  ];
}

void main(){

  /// Ścieżki plików YAML śpiewnika (oficjalne i ukryte).
  final List<File> allFiles = <File>[
    for(final String dir in const <String>[PublishedSongsYaml.officialDir, PublishedSongsYaml.hiddenDir])
      for(final File file in Directory(dir).listSync().whereType<File>())
        if(file.path.endsWith(kSongYamlExtension)) file,
  ]..sort((File a, File b) => a.path.compareTo(b.path));

  test('śpiewnik jest', () => expect(allFiles.length, greaterThan(2000)));

  // Jedno przejście po całym śpiewniku (oficjalne i ukryte): każdy plik YAML
  // czytany raz; pilnuje zapisu YAML bajt w bajt, Song.toMap/fromMap, JSON
  // oraz SongDraft.fromMap i SongDraft.fromSong.
  test('cały śpiewnik: YAML, Song, JSON i SongDraft bez strat', (){
    final List<String> errors = <String>[];
    for(final File file in allFiles){
      try {
        final String text = file.readAsStringSync();
        final (String id, Map<String, Object?> map) = songFromYaml(text);
        if(songToYaml(id, map) != text){
          errors.add('${file.path}: songToYaml(id, map) różni się od pliku');
        }
        final Song song = Song.fromMap(id, map);
        final Map<String, Object?> written = song.toMap();
        if(!_deepEqualsOrdered(written, map)){
          errors.add('${file.path}: Song.toMap różni się od mapy z YAML');
        }
        final List<Object?> fp = _songFingerprint(song);
        if(!_deepEqualsOrdered(_songFingerprint(Song.fromMap(id, written)), fp)){
          errors.add('${file.path}: Song.fromMap(toMap) zmieniło piosenkę');
        }
        final Map<String, Object?> decoded = (jsonDecode(jsonEncode(written)) as Map<Object?, Object?>).cast<String, Object?>();
        if(!_deepEqualsOrdered(_songFingerprint(Song.fromMap(id, decoded)), fp)){
          errors.add('${file.path}: JSON round-trip zmienił piosenkę');
        }
        final SongDraft fromMapDraft = SongDraft.fromMap(id, map);
        final Song(:SongHeader header, :SongContent content) = song;
        if(fromMapDraft.title != header.title ||
            !_deepEqualsOrdered(fromMapDraft.performers, header.performers) ||
            !_deepEqualsOrdered(fromMapDraft.tags, header.tags) ||
            fromMapDraft.youtubeVideoId != header.youtubeVideoId ||
            !_deepEqualsOrdered(fromMapDraft.hidTitles, content.hidTitles) ||
            !_deepEqualsOrdered(fromMapDraft.origins, content.origins) ||
            !_deepEqualsOrdered(fromMapDraft.authors, content.authors) ||
            !_deepEqualsOrdered(fromMapDraft.composers, content.composers) ||
            fromMapDraft.releaseDate != content.releaseDate ||
            fromMapDraft.contribRefs.length != content.contribRefs.length ||
            header.hasChords != content.hasChords){
          errors.add('${file.path}: SongDraft.fromMap niezgodny z Song');
        }
        final SongDraft fromSongDraft = SongDraft.fromSong(song);
        final SongContent draftContent = fromSongDraft.content;
        if(draftContent.text != fromSongDraft.text ||
            draftContent.chords != fromSongDraft.chords ||
            draftContent.hasChords != fromSongDraft.hasChords ||
            !_deepEqualsOrdered(draftContent.authors, fromSongDraft.authors) ||
            draftContent.parts.length != fromSongDraft.songParts.length){
          errors.add('${file.path}: SongDraft.fromSong.content niezgodny z SongDraft');
        }
      } on Object catch(e){
        errors.add('${file.path}: $e');
      }
    }
    expect(errors, isEmpty, reason: errors.take(10).join('\n'));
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

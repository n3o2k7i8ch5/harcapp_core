import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/song_book/song_element.dart';
import 'package:harcapp_core/song_book/song_editor/song_raw.dart';

SongRaw _song({required bool hasRefren, String refrenText = '', String refrenChords = ''}) {
  final song = SongRaw.empty(id: 'test_id')
    ..title = 'Tytuł'
    ..hasRefren = hasRefren;
  song.refrenPart = SongPart.from(SongElement(refrenText, refrenChords, true));
  song.songParts = [
    SongPart.from(SongElement('Zwrotka', 'a d', false)),
    song.refrenPart,
  ];
  return song;
}

void main() {
  group('SongRaw.toApiJsonMap', () {
    test('empty refrain: left out of the map, song.hasRefren untouched', () {
      final song = _song(hasRefren: true);

      final map = song.toApiJsonMap(withId: false);

      expect(song.hasRefren, isTrue);
      expect(map.containsKey('refren'), isFalse);
      expect(map['parts'], [
        {'text': 'Zwrotka', 'chords': 'a d', 'shift': false},
      ]);
      // Serialising again gives the same result.
      expect(song.toApiJsonMap(withId: false), map);
    });

    test('normal song with a refrain: map unchanged', () {
      final song = _song(hasRefren: true, refrenText: 'Refren', refrenChords: 'C G');

      final map = song.toApiJsonMap(withId: false);

      expect(song.hasRefren, isTrue);
      expect(map['refren'], {'text': 'Refren', 'chords': 'C G', 'shift': true});
      expect(map['parts'], [
        {'text': 'Zwrotka', 'chords': 'a d', 'shift': false},
        {'refren': 1},
      ]);
      expect(song.toApiJsonMap().keys.single, 'test_id');
    });

    test('hasRefren false: refrain left out and stays false', () {
      final song = _song(hasRefren: false, refrenText: 'Refren', refrenChords: 'C G');

      final map = song.toApiJsonMap(withId: false);

      expect(song.hasRefren, isFalse);
      expect(map.containsKey('refren'), isFalse);
      expect((map['parts'] as List).length, 1);
    });
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/song_book/song_element.dart';
import 'package:harcapp_core/song_book/song.dart';
import 'package:harcapp_core/song_book/song_editor/song_raw.dart';
import 'package:harcapp_core/song_book/song_text.dart';
import 'package:harcapp_core/values/people/contributor_ref.dart';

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

  group('SongRaw.fromSong', () {
    test('lists are copies: editing the raw works on const defaults and leaves the song alone', () {
      final song = Song(SongHeader(id: 'own-1', title: 'Tytuł'), SongContent(SongBody.empty));
      final raw = SongRaw.fromSong(song);

      raw.contribRefs.add(const ContributorRef(emailRef: 'a@b.pl'));
      raw.tags..add('#Ognisko')..sort();
      raw.hidTitles.add('Inny tytuł');
      raw.authors.add('Autor');
      raw.composers.add('Kompozytor');
      raw.performers.add('Wykonawca');
      raw.origins.clear();

      expect(song.content.contribRefs, isEmpty);
      expect(song.header.tags, isEmpty);
      expect(song.content.hidTitles, isEmpty);
      expect(song.content.authors, isEmpty);
      expect(song.content.composers, isEmpty);
      expect(song.header.performers, isEmpty);
    });

    test('editing the raw of a filled song does not change the song', () {
      final song = Song(
        SongHeader(id: 'own-1', title: 'Tytuł', tags: ['#Ognisko'], performers: ['Wykonawca']),
        SongContent(SongBody.empty, authors: ['Autor'], contribRefs: [const ContributorRef(emailRef: 'a@b.pl')]),
      );
      final raw = SongRaw.fromSong(song);

      raw.tags.remove('#Ognisko');
      raw.performers.clear();
      raw.authors.add('Drugi');
      raw.contribRefs.removeAt(0);

      expect(song.header.tags, ['#Ognisko']);
      expect(song.header.performers, ['Wykonawca']);
      expect(song.content.authors, ['Autor']);
      expect(song.content.contribRefs, hasLength(1));
    });
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/song_book/displayed_song.dart';
import 'package:harcapp_core/song_book/song.dart';

import 'song_widget_test_utils.dart';

final Song _song = Song.fromMap('o!_ognisko', {
  'title': 'Płonie ognisko',
  'parts': [{'text': 'Płonie ognisko i szumią knieje', 'chords': 'a C', 'shift': false}],
});

void main(){

  group('DisplayedSong: transpozycja', (){

    test('w górę i w dół o półton: zapis w magazynie, nowy stan od razu', (){
      final TestUserStates states = TestUserStates();
      final DisplayedSong song = DisplayedSong(_song, states);
      expect(song.canTranspose, isTrue);

      expect(song.transposeUp(), 1);
      expect(states.chordShifts['o!_ognisko'], 1);
      expect(song.state.chordShift, 1);
      expect(song.chords, 'b Cis');

      expect(song.transposeDown(), 0);
      expect(song.chords, 'a C');
    });

    test('w obrębie oktawy: w dół od zera to 11, w górę od 11 to zero', (){
      final DisplayedSong song = DisplayedSong(_song, TestUserStates());
      expect(song.transposeDown(), 11);
      expect(song.chords, 'gis H');
      expect(song.transposeUp(), 0);
    });

    test('bez magazynu: nie da się transponować', (){
      final DisplayedSong song = DisplayedSong(_song);
      expect(song.canTranspose, isFalse);
      expect(song.transposeUp, throwsStateError);
      expect(song.transposeDown, throwsStateError);
      expect(song.state.chordShift, 0);
    });

  });

}

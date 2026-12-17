import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/song_book/song.dart';
import 'package:harcapp_core/song_book/song_rate.dart';
import 'package:harcapp_core/song_book/song_reading.dart';
import 'package:harcapp_core/song_book/song_user_state.dart';

void main(){

  test('wartość: równość po ocenie i transpozycji, domyślnie nic', (){
    expect(const SongUserState(), SongUserState.none);
    expect(SongUserState.none.rate, isNull);
    expect(SongUserState.none.chordShift, 0);
    expect(const SongUserState(rate: SongRate.rate3, chordShift: 2), const SongUserState(rate: SongRate.rate3, chordShift: 2));
    expect(const SongUserState(rate: SongRate.rate3), isNot(const SongUserState(rate: SongRate.rate4)));
    expect(const SongUserState(chordShift: 1), isNot(SongUserState.none));
  });

  test('pokazana piosenka transponuje chwyty o stan użytkownika', (){
    final Song song = Song.fromMap('o!_a', {
      'title': 'A',
      'parts': [{'text': 'la', 'chords': 'a C', 'shift': false}],
    });
    expect(SongReading(song.header, song.content, const SongUserState(chordShift: 2)).chords, song.content.chordsShiftedBy(2));
    expect(SongReading(song.header, song.content, const SongUserState(chordShift: 2)).chords, isNot(song.content.chordsShiftedBy(0)));
  });

}

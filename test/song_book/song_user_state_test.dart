import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/song_book/song_rate.dart';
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

  test('transpozycja w jednej oktawie: 0–11', (){
    expect(normalizedChordShift(0), 0);
    expect(normalizedChordShift(11), 11);
    expect(normalizedChordShift(12), 0);
    expect(normalizedChordShift(13), 1);
    expect(normalizedChordShift(-1), 11);
  });

  test('przesunięcie o półtony: w obie strony, w jednej oktawie', (){
    expect(chordShiftBySemitones(0, 1), 1);
    expect(chordShiftBySemitones(11, 1), 0);
    expect(chordShiftBySemitones(0, -1), 11);
    expect(chordShiftBySemitones(5, -2), 3);
    expect(chordShiftBySemitones(3, 0), 3);
  });

}

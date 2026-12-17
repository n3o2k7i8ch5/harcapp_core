import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/comm_classes/sha_pref.dart';
import 'package:harcapp_core/song_book/displayed_song.dart';
import 'package:harcapp_core/song_book/sha_pref_song_user_state_store.dart';
import 'package:harcapp_core/song_book/song.dart';
import 'package:harcapp_core/song_book/song_rate.dart';
import 'package:harcapp_core/song_book/song_user_state.dart';

/// Klucze i semantyka apki: skasowane zostaje jako 0.
final ShaPrefSongUserStateStore _app = ShaPrefSongUserStateStore(
  rateKey: (songId) => 'SHA_PREF_SPIEWNIK_SONG_RATE_$songId',
  chordShiftKey: (songId) => 'SHA_PREF_SPIEWNIK_SONG_CHORDS_SHIFT_$songId',
  keepCleared: true,
);

/// Klucze i semantyka strony: skasowane znika.
final ShaPrefSongUserStateStore _web = ShaPrefSongUserStateStore(
  rateKey: (songId) => 'SHA_PREF_SONG_BOOK_RATE_$songId',
  chordShiftKey: (songId) => 'SHA_PREF_SONG_BOOK_CHORD_SHIFT_$songId',
  keepCleared: false,
);

void main(){

  late Map<String, Object> prefs;

  setUp((){
    prefs = {};
    ShaPref.setCustomMethodsWithMap(prefs);
  });

  group('klucze apki, skasowane jako 0', (){

    test('stan pod dawnymi kluczami', () async {
      prefs['SHA_PREF_SPIEWNIK_SONG_RATE_o!_a'] = 4;
      prefs['SHA_PREF_SPIEWNIK_SONG_CHORDS_SHIFT_o!_a'] = 3;
      expect(_app.of('o!_a'), const SongUserState(rate: SongRate.rate4, chordShift: 3));
      expect(_app.of('o!_b'), SongUserState.none);

      await _app.setRate('o!_b', SongRate.rate2);
      await _app.setChordShift('o!_b', 5);
      expect(prefs['SHA_PREF_SPIEWNIK_SONG_RATE_o!_b'], 2);
      expect(prefs['SHA_PREF_SPIEWNIK_SONG_CHORDS_SHIFT_o!_b'], 5);
    });

    test('skasowana ocena i zerowa transpozycja: 0, a nie brak klucza', () async {
      expect(_app.hasRate('o!_a'), isFalse);
      expect(_app.hasChordShift('o!_a'), isFalse);

      await _app.setRate('o!_a', null);
      await _app.setChordShift('o!_a', 12);
      expect(prefs, {'SHA_PREF_SPIEWNIK_SONG_RATE_o!_a': 0, 'SHA_PREF_SPIEWNIK_SONG_CHORDS_SHIFT_o!_a': 0});
      expect(_app.hasRate('o!_a'), isTrue);
      expect(_app.hasChordShift('o!_a'), isTrue);
      expect(_app.of('o!_a'), SongUserState.none);
    });

    test('transpozycja w jednej oktawie; bez normalizacji — tak, jak jest', () async {
      await _app.setChordShift('o!_a', -1);
      expect(_app.of('o!_a').chordShift, 11);
      await _app.setChordShift('o!_a', 14, normalize: false);
      expect(prefs['SHA_PREF_SPIEWNIK_SONG_CHORDS_SHIFT_o!_a'], 14);
    });

  });

  group('klucze strony, skasowane znika', (){

    test('stan pod dawnymi kluczami', () async {
      prefs['SHA_PREF_SONG_BOOK_CHORD_SHIFT_o!_a'] = 3;
      expect(_web.of('o!_a'), const SongUserState(chordShift: 3));

      await _web.setChordShift('o!_a', 13);
      await _web.setRate('o!_a', SongRate.rate4);
      expect(prefs, {'SHA_PREF_SONG_BOOK_CHORD_SHIFT_o!_a': 1, 'SHA_PREF_SONG_BOOK_RATE_o!_a': 4});
    });

    test('skasowana ocena i zerowa transpozycja kasują klucz', () async {
      await _web.setRate('o!_a', SongRate.rate4);
      await _web.setChordShift('o!_a', 2);
      await _web.setRate('o!_a', null);
      await _web.setChordShift('o!_a', -12);
      expect(prefs, isEmpty);
      expect(_web.hasRate('o!_a'), isFalse);
      expect(_web.of('o!_a'), SongUserState.none);
    });

  });

  test('zapis: wartość w of od razu, przed końcem zapisu', () async {
    final Future<void> rated = _app.setRate('o!_a', SongRate.rate2);
    final Future<void> shifted = _web.setChordShift('o!_a', 2);
    expect(_app.of('o!_a').rate, SongRate.rate2);
    expect(_web.of('o!_a').chordShift, 2);
    await Future.wait([rated, shifted]);
  });

  test('otwarta piosenka pokazuje chwyty po transpozycji, bez otwierania od nowa', () async {
    final DisplayedSong song = DisplayedSong(Song.fromMap('o!_a', {
      'title': 'Płonie ognisko',
      'parts': [{'text': 'Płonie ognisko\ni szumią knieje', 'chords': 'a C\nG a', 'shift': false}],
    }), _web);
    expect(song.chords, 'a C\nG a');

    await _web.setChordShift(song.id, 1);
    expect(song.chords, 'b Cis\nGis b');
  });

}

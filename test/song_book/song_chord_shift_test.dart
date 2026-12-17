import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/song_book/displayed_song.dart';
import 'package:harcapp_core/song_book/providers.dart';
import 'package:harcapp_core/song_book/song.dart';
import 'package:harcapp_core/song_book/song_chord_shift.dart';
import 'package:harcapp_core/song_book/song_rate.dart';
import 'package:harcapp_core/song_book/song_user_state.dart';

import 'playback/test_settings.dart';

/// Stan użytkownika w pamięci; zapis widać od razu.
class _States implements SongUserStateStore{

  final Map<String, int> chordShifts = {};

  @override
  SongUserState of(String songId) => SongUserState(chordShift: chordShifts[songId] ?? 0);

  @override
  Future<void> setRate(String songId, SongRate? rate) async {}

  @override
  Future<void> setChordShift(String songId, int chordShift){
    chordShifts[songId] = chordShift;
    return Future.value();
  }

}

final Song _song = Song.fromMap('o!_ognisko', {
  'title': 'Płonie ognisko',
  'parts': [{'text': 'Płonie ognisko i szumią knieje', 'chords': 'a C', 'shift': false}],
});

/// Woła [shiftSongChords] w drzewie z ustawieniami śpiewnika.
Future<int?> _shift(WidgetTester tester, DisplayedSong song, SongUserStateStore? states, TextSizeProvider prov, {required bool up}) async {
  int? result;
  await tester.pumpWidget(HarcAppSongBook(
    Builder(builder: (context){
      result = shiftSongChords(context, song, states, prov, up: up);
      return const SizedBox.shrink();
    }),
    TestSettings(),
  ));
  return result;
}

void main(){

  late _States states;
  late TextSizeProvider prov;
  late int notified;

  setUp((){
    states = _States();
    prov = TextSizeProvider(TextScaler.noScaling)
      ..tryInit(DisplayedSong(_song), 400, chordsVisible: true);
    notified = 0;
    prov.addListener(() => notified++);
  });

  testWidgets('w górę: zapis od razu, rozmiar tekstu przeliczony, nowa transpozycja', (tester) async {
    final DisplayedSong song = DisplayedSong(_song, states);
    expect(await _shift(tester, song, states, prov, up: true), 1);
    expect(states.chordShifts['o!_ognisko'], 1);
    expect(song.chords, 'b Cis');
    expect(notified, 1);
  });

  testWidgets('w dół od zera: modulo 12', (tester) async {
    final DisplayedSong song = DisplayedSong(_song, states);
    expect(await _shift(tester, song, states, prov, up: false), 11);
    expect(states.chordShifts['o!_ognisko'], 11);
  });

  testWidgets('bez magazynu: null, nic się nie zmienia', (tester) async {
    final DisplayedSong song = DisplayedSong(_song);
    expect(await _shift(tester, song, null, prov, up: true), isNull);
    expect(song.chords, 'a C');
    expect(notified, 0);
  });

}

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

/// Szerokość kolumny, w której `a C` mieści się czcionką 18, a szersze
/// `b Cis` dopiero 17 — przeliczenie musi zobaczyć nowe chwyty.
const double _maxWidth = 640;

/// Kontekst z ustawieniami śpiewnika; [shiftSongChords] wołane już po
/// zbudowaniu, nie w trakcie.
Future<BuildContext> _context(WidgetTester tester) async {
  await tester.pumpWidget(HarcAppSongBook(const SizedBox.shrink(), TestSettings()));
  return tester.element(find.byType(SizedBox));
}

void main(){

  late _States states;
  late DisplayedSong song;
  late TextSizeProvider prov;
  late int notified;

  setUp((){
    states = _States();
    song = DisplayedSong(_song, states);
    prov = TextSizeProvider(TextScaler.noScaling)
      ..tryInit(song, _maxWidth, chordsVisible: true);
    notified = 0;
    prov.addListener(() => notified++);
  });

  testWidgets('w górę: zapis od razu, rozmiar tekstu przeliczony z nowymi chwytami, nowa transpozycja', (tester) async {
    expect(prov.value, 18);
    expect(shiftSongChords(await _context(tester), song, states, prov, up: true), 1);
    expect(states.chordShifts['o!_ognisko'], 1);
    expect(song.chords, 'b Cis');
    expect(notified, 1);
    expect(prov.value, 17);
  });

  testWidgets('w dół od zera: modulo 12', (tester) async {
    expect(shiftSongChords(await _context(tester), song, states, prov, up: false), 11);
    expect(states.chordShifts['o!_ognisko'], 11);
    expect(song.chords, 'gis H');
  });

}

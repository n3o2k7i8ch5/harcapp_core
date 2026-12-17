import 'dart:async';

import 'package:flutter/widgets.dart';

import '../comm_widgets/chord_shifter.dart';
import 'displayed_song.dart';
import 'providers.dart';
import 'song_user_state.dart';

/// Transpozycja piosenki [song] o ton w górę albo w dół (klik i przytrzymanie
/// chwytów), wspólna dla apki i strony. Bez czekania na zapis: nowa wartość
/// jest w [userStates] od razu, a szablon zaraz rysuje chwyty od nowa. Inne
/// chwyty bywają szersze — tekst [textSizeProv] przemierza na nowo.
/// Zwraca nową transpozycję; `null` — bez magazynu ([userStates]), nic się
/// nie zmienia.
int? shiftSongChords(
  BuildContext context,
  DisplayedSong song,
  SongUserStateStore? userStates,
  TextSizeProvider textSizeProv, {
  required bool up,
}){
  if(userStates == null) return null;
  final int chordShift = song.state.chordShift;
  unawaited(userStates.setChordShift(
    song.id,
    up? ChordShifter.shiftToneUp(chordShift): ChordShifter.shiftToneDown(chordShift),
  ));
  textSizeProv.recalculate(
    song,
    chordsVisible: ShowChordsProvider.of(context).showChords,
    textScaler: MediaQuery.textScalerOf(context),
  );
  return song.state.chordShift;
}

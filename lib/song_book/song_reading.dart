import 'song_content.dart';
import 'song_header.dart';
import 'song_rate.dart';

/// Stan czytelnika piosenki: ocena i transpozycja chwytów. Trzyma go apka
/// albo strona (np. w pamięci telefonu); piosenka tylko go pokazuje.
abstract interface class SongReaderState{

  SongRate? get rate;
  int get chordShift;

  /// Bez oceny i bez transpozycji — np. podgląd w edytorze.
  static const SongReaderState none = _NoReaderState();

}

class _NoReaderState implements SongReaderState{
  const _NoReaderState();
  @override SongRate? get rate => null;
  @override int get chordShift => 0;
}

/// To, co pokazuje strona piosenki: nagłówek, treść i stan czytelnika.
/// Tworzona na bieżąco — nie trzymać w stanie widżetu, bo treść (np. podgląd
/// w edytorze) zmienia się pod spodem.
class SongReading{

  final SongHeader header;
  final SongContent content;
  final SongReaderState state;

  SongReading(this.header, this.content, [this.state = SongReaderState.none]);

  String get text => content.text;

  /// Chwyty po transpozycji [SongReaderState.chordShift]
  /// ([SongContent.chordsShiftedBy]).
  String get chords => content.chordsShiftedBy(state.chordShift);

  bool get hasChords => content.hasChords;
  String get lineNumStr => content.lineNumStr;
  int get lineCount => content.lineCount;

}

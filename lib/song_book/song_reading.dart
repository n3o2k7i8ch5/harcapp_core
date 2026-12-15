import 'package:harcapp_core/comm_widgets/chord_shifter.dart';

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

  // Przesunięte chwyty: jedna wersja na treść, póki transpozycja ta sama —
  // szablon czyta je wiele razy, a [SongReading] powstaje przy każdym odczycie.
  static final Expando<(int, String)> _shiftedChords = Expando();

  String get text => content.text;

  /// Chwyty po transpozycji [SongReaderState.chordShift]. Bez transpozycji —
  /// tak, jak je zapisano: [ChordShifter] upraszcza nieobsługiwane akordy
  /// (`Dadd11` → `D`), a podgląd w edytorze ma pokazać to, co wpisano.
  String get chords{
    final int shift = state.chordShift;
    if(shift == 0) return content.chords;
    final (int, String)? cached = _shiftedChords[content];
    if(cached != null && cached.$1 == shift) return cached.$2;
    final String shifted = ChordShifter.run(content.chords, shift);
    _shiftedChords[content] = (shift, shifted);
    return shifted;
  }

  bool get hasChords => content.hasChords;
  String get lineNumStr => content.lineNumStr;
  int get lineCount => content.lineCount;

}

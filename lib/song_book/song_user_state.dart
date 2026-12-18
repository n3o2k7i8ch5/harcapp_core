import 'song_rate.dart';

/// To, co użytkownik ustawił przy piosence: ocena i transpozycja chwytów.
/// Wartość — nie zmienia się; nowy stan czyta się z [SongUserStateStore].
///
/// Wspomnień tu nie ma: są tylko w apce (pliki, osobna synchronizacja).
final class SongUserState{

  const SongUserState({this.rate, this.chordShift = 0});

  /// Bez oceny i bez transpozycji.
  static const SongUserState none = SongUserState();

  final SongRate? rate;

  final int chordShift;

  @override
  bool operator ==(Object other) =>
      other is SongUserState && rate == other.rate && chordShift == other.chordShift;

  @override
  int get hashCode => Object.hash(rate, chordShift);

  @override
  String toString() => 'SongUserState(rate: $rate, chordShift: $chordShift)';

}

/// Transpozycja sprowadzona do jednej oktawy: 0–11 półtonów w górę.
/// Magazyny zapisują zmiany użytkownika ([SongUserStateStore.setChordShift])
/// po tej normalizacji.
int normalizedChordShift(int chordShift) => chordShift % 12;

/// Transpozycja [chordShift] przesunięta o [semitones] półtonów (ujemne — w
/// dół), znormalizowana ([normalizedChordShift]).
int chordShiftBySemitones(int chordShift, int semitones) =>
    normalizedChordShift(chordShift + semitones);

/// Magazyn stanu użytkownika ([SongUserState]) po id piosenki: odczyt i
/// zapis zmian użytkownika (ocena, transpozycja chwytów).
///
/// Apka i strona trzymają go w ShaPref (`ShaPrefSongUserStateStore`);
/// w apce zmiany użytkownika idą też na serwer. Otwarta piosenka
/// (`DisplayedSong`) czyta z niego swój stan na bieżąco.
///
/// Zapis jest widoczny w [of] od razu po wywołaniu; `Future` kończy się po
/// trwałym zapisie. Synchronizację oznacza opakowanie magazynu.
abstract interface class SongUserStateStore{

  /// Stan piosenki [songId]; [SongUserState.none], gdy nic nie ustawiono.
  SongUserState of(String songId);

  /// Ustawia ocenę; `null` kasuje ocenę.
  Future<void> setRate(String songId, SongRate? rate);

  /// Ustawia transpozycję chwytów, znormalizowaną
  /// ([normalizedChordShift]).
  Future<void> setChordShift(String songId, int chordShift);

}

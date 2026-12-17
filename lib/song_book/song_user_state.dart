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

  /// O ile półtonów przesunąć chwyty.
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

/// Magazyn stanu użytkownika ([SongUserState]) po id piosenki: odczyt i
/// zapis zmian użytkownika (ocena, transpozycja chwytów).
///
/// Apka i strona trzymają go w ShaPref (`ShaPrefSongUserStateStore`);
/// w apce zmiany użytkownika idą też na serwer. Otwarta piosenka
/// (`DisplayedSong`) czyta z niego swój stan na bieżąco.
///
/// Nowy stan jest w [of] od razu po wywołaniu zapisu (przed końcem jego
/// `Future`); `Future` kończy się, gdy stan jest zapisany na trwałe.
///
/// Metody zapisu to zmiany użytkownika. Gdzie stan jest synchronizowany,
/// oznacza je do wysłania opakowanie magazynu.
abstract interface class SongUserStateStore{

  /// Stan piosenki [songId]; [SongUserState.none], gdy nic nie ustawiono.
  SongUserState of(String songId);

  /// Ustawia ocenę; `null` kasuje ocenę.
  Future<void> setRate(String songId, SongRate? rate);

  /// Ustawia transpozycję chwytów, znormalizowaną
  /// ([normalizedChordShift]).
  Future<void> setChordShift(String songId, int chordShift);

}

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

/// Stan użytkownika ([SongUserState]) po id piosenki — tylko do odczytu.
/// Tyle potrzebuje pokazywana piosenka (`DisplayedSong`) i śpiewnik
/// (`SongBook`). Zapis — w magazynie, który to implementuje (w apce
/// [SongUserStateStore]; strona zapisuje tylko transpozycję, po swojemu).
///
/// Nowy stan jest w [of] od razu po wywołaniu zapisu (przed końcem jego
/// `Future`) i wtedy też idzie do [changes] — asynchronicznie, jak każdy
/// `Stream`: słuchacz dostaje zmianę, gdy wartość już jest w [of].
abstract interface class SongUserStateReader{

  /// Stan piosenki [songId]; [SongUserState.none], gdy nic nie ustawiono.
  SongUserState of(String songId);

  /// Id piosenek, których stan się zmienił — także nie przez użytkownika
  /// (np. synchronizacja). Zmiany wielu piosenek naraz (np. stan z serwera)
  /// mogą przyjść jednym zdarzeniem.
  Stream<Set<String>> get changes;

}

/// Magazyn stanu użytkownika ([SongUserState]) z zapisem zmian
/// użytkownika: oceny i transpozycji. W apce — pamięć telefonu
/// synchronizowana z kontem.
///
/// Metody zapisu to zmiany użytkownika. Magazyn, który synchronizuje stan,
/// sam oznacza je do wysłania. `Future` zapisu kończy się, gdy stan jest
/// zapisany na trwałe; nowy stan widać wcześniej ([SongUserStateReader]).
abstract interface class SongUserStateStore implements SongUserStateReader{

  /// Ustawia ocenę; `null` kasuje ocenę.
  Future<void> setRate(String songId, SongRate? rate);

  /// Ustawia transpozycję chwytów, znormalizowaną
  /// ([normalizedChordShift]).
  Future<void> setChordShift(String songId, int chordShift);

}

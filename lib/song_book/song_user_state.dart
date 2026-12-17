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

/// Magazyn stanu użytkownika ([SongUserState]) po id piosenki. W apce —
/// pamięć telefonu synchronizowana z kontem, na stronie — przeglądarka.
///
/// Metody zapisu to zmiany użytkownika. Magazyn, który synchronizuje stan,
/// sam oznacza je do wysłania.
///
/// Nowy stan jest w [of] od razu po wywołaniu zapisu (przed końcem
/// `Future`), a `Future` kończy się, gdy stan jest zapisany na trwałe.
abstract interface class SongUserStateStore{

  /// Stan piosenki [songId]; [SongUserState.none], gdy nic nie ustawiono.
  SongUserState of(String songId);

  /// Ustawia ocenę; `null` kasuje ocenę.
  Future<void> setRate(String songId, SongRate? rate);

  /// Ustawia transpozycję chwytów.
  Future<void> setChordShift(String songId, int chordShift);

  /// Id piosenek, których stan się zmienił — także nie przez użytkownika
  /// (np. synchronizacja). Zmiany wielu piosenek naraz (np. stan z serwera)
  /// mogą przyjść jednym zdarzeniem.
  Stream<Set<String>> get changes;

}

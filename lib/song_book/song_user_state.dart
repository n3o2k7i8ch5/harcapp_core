import 'song_rate.dart';
import 'song_reading.dart';

/// To, co użytkownik ustawił przy piosence: ocena i transpozycja chwytów.
/// Wartość — nie zmienia się; nowy stan czyta się z [SongUserStateStore].
///
/// Wspomnień tu nie ma: są tylko w apce (pliki, osobna synchronizacja).
final class SongUserState implements SongReaderState{

  const SongUserState({this.rate, this.chordShift = 0});

  /// Bez oceny i bez transpozycji.
  static const SongUserState none = SongUserState();

  @override
  final SongRate? rate;

  /// O ile półtonów przesunąć chwyty.
  @override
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
abstract interface class SongUserStateStore{

  /// Stan piosenki [songId]; [SongUserState.none], gdy nic nie ustawiono.
  SongUserState of(String songId);

  /// Ustawia ocenę; `null` kasuje ocenę.
  Future<void> setRate(String songId, SongRate? rate);

  /// Ustawia transpozycję chwytów.
  Future<void> setChordShift(String songId, int chordShift);

  /// Id piosenek, których stan się zmienił — także nie przez użytkownika
  /// (np. synchronizacja).
  Stream<String> get changes;

}

import '../comm_classes/sha_pref.dart';
import 'song_rate.dart';
import 'song_user_state.dart';

/// [SongUserStateStore] w ShaPref (telefon / localStorage): ocena
/// i transpozycja pod kluczami po id piosenki, tymi samymi co zawsze
/// ([rateKey], [chordShiftKey]) — zapisany stan zostaje. Synchronizacji nie
/// zna; zmiany do wysłania oznacza opakowanie (w apce
/// `SyncedSongUserStateStore`).
final class ShaPrefSongUserStateStore implements SongUserStateStore{

  const ShaPrefSongUserStateStore({
    required this.rateKey,
    required this.chordShiftKey,
    required this.keepCleared,
  });

  /// Klucz ShaPref oceny piosenki [songId].
  final String Function(String songId) rateKey;

  /// Klucz ShaPref transpozycji piosenki [songId].
  final String Function(String songId) chordShiftKey;

  /// Skasowaną ocenę i zerową transpozycję zapisuje jako 0 (nie usuwa klucza),
  /// by odróżnić skasowane od nieustawionych ([hasRate], [hasChordShift]);
  /// w apce skasowanie też idzie na serwer.
  final bool keepCleared;

  @override
  SongUserState of(String songId) => SongUserState(
    rate: songRateFromInt(ShaPref.getInt(rateKey(songId), 0)),
    chordShift: ShaPref.getInt(chordShiftKey(songId), 0),
  );

  /// Czy ocena jest zapisana — przy [keepCleared] także skasowana.
  bool hasRate(String songId) => ShaPref.exists(rateKey(songId));

  /// Czy transpozycja jest zapisana — przy [keepCleared] także zerowa.
  bool hasChordShift(String songId) => ShaPref.exists(chordShiftKey(songId));

  // Wartość jest w ShaPref już po wywołaniu zapisu, przed jego `await`.
  @override
  Future<void> setRate(String songId, SongRate? rate) => !keepCleared && rate == null?
    ShaPref.remove(rateKey(songId)):
    ShaPref.setInt(rateKey(songId), songRateToInt(rate));

  /// [normalize] `false` — wartość tak, jak jest (w apce transpozycja
  /// z serwera, zapisywana zawsze tak, jak przyszła).
  @override
  Future<void> setChordShift(String songId, int chordShift, {bool normalize = true}){
    if(normalize) chordShift = normalizedChordShift(chordShift);
    return !keepCleared && chordShift == 0?
      ShaPref.remove(chordShiftKey(songId)):
      ShaPref.setInt(chordShiftKey(songId), chordShift);
  }

}

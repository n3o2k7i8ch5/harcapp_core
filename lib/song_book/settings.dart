import 'package:harcapp_core/chords/model/instrument.dart';
import 'package:harcapp_core/song_book/playback/autoplay_mode.dart';

abstract class SongBookSettingsTemplate{

  bool get alwaysOnScreen;
  set alwaysOnScreen(bool value);

  bool get scrollText;
  set scrollText(bool value);

  // Lines per second, between 0.05 and 0.5
  double get autoscrollTextSpeed;
  set autoscrollTextSpeed(double value);

  bool get showChords;
  set showChords(bool value);

  bool get chordsTrailing;
  set chordsTrailing(bool value);

  bool get chordsDrawShow;
  set chordsDrawShow(bool value);

  InstrumentType get chordsDrawType;
  set chordsDrawType(InstrumentType value);

  bool get isDrawChordsBarVisible => showChords&&chordsDrawShow;

  /// Czy grający pasek odtwarzania przykleja się do góry ekranu. Domyślnie
  /// tak; gospodarz, który to ustawienie wystawia użytkownikowi, nadpisuje
  /// oba — dlatego nie abstrakcyjne, żeby reszta gospodarzy nie musiała.
  bool get stickyPlaybackBar => true;
  set stickyPlaybackBar(bool value) {}

  /// Czy piosenki w formacie `syl` pokazywać z chwytami nad sylabami
  /// (inaczej — jak w starym formacie, chwyty w kolumnie obok). Domyślnie
  /// tak, pamiętane do końca sesji; gospodarz, który chce je zapisać,
  /// nadpisuje oba.
  bool get sylView => _sylView;
  set sylView(bool value) => _sylView = value;
  bool _sylView = true;

  /// Co po skończonym nagraniu.
  AutoplayMode get autoplayMode;
  set autoplayMode(AutoplayMode value);

  /// Czy [AutoplayMode.next] losuje piosenkę zamiast brać następną.
  bool get autoplayRandom;
  set autoplayRandom(bool value);

}
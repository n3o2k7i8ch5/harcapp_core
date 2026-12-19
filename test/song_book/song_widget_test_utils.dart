import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/chords/model/instrument.dart';
import 'package:harcapp_core/comm_classes/color_pack.dart';
import 'package:harcapp_core/song_book/playback/autoplay_mode.dart';
import 'package:harcapp_core/song_book/providers.dart';
import 'package:harcapp_core/song_book/settings.dart';
import 'package:harcapp_core/song_book/song.dart';
import 'package:harcapp_core/song_book/song_book.dart';
import 'package:harcapp_core/song_book/song_rate.dart';
import 'package:harcapp_core/song_book/song_user_state.dart';
import 'package:harcapp_core/song_book/widgets/song_text_pinch.dart';
import 'package:harcapp_core/song_book/widgets/song_widget_template.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';

/// Wspólne dla testów [SongWidgetTemplate], szczypania i paska rozmiaru.
class TestSettings extends SongBookSettingsTemplate{
  @override bool alwaysOnScreen = false;
  @override bool scrollText = false;
  @override double autoscrollTextSpeed = 0.1;
  @override bool showChords = true;
  @override bool chordsTrailing = false;
  @override bool chordsDrawShow = false;
  @override InstrumentType chordsDrawType = InstrumentType.GUITAR;
  @override AutoplayMode autoplayMode = AutoplayMode.one;
  @override bool autoplayRandom = false;
}

/// Transpozycje w pamięci; zapis widać od razu.
class TestUserStates implements SongUserStateStore{

  final Map<String, int> chordShifts = {};

  @override
  SongUserState of(String songId) => SongUserState(chordShift: chordShifts[songId] ?? 0);

  @override
  Future<void> setRate(String songId, SongRate? rate) async {}

  @override
  Future<void> setChordShift(String songId, int chordShift) async => chordShifts[songId] = chordShift;

}

/// Z [userStates] — do transpozycji.
DisplayedSong testSong(String text, {String chords = 'a', SongUserStateStore? userStates, String id = 'own_1'}) => DisplayedSong(Song.fromMap(id, {
  'title': 'Piosenka',
  'parts': [{'text': text, 'chords': chords, 'shift': false}],
}), userStates);

void _noSize(BuildContext context, bool changedSize){}

final TestSettings testSettings = TestSettings();

/// Rozmiar zmieniany przyciskami (i szczypaniem), gdy [resizable]; bez
/// [minusEnabled] — `−` nieaktywny.
Future<void> pump(WidgetTester tester, DisplayedSong song, {
  bool resizable = true,
  bool minusEnabled = true,
  void Function(BuildContext, bool)? onMinusTap,
  void Function(BuildContext, bool)? onPlusTap,
  void Function(BuildContext)? onMinusAndPlusTap,
  void Function(BuildContext)? onTextSizeChanged,
  bool transposeOnChordTap = true,
  void Function(int chordShift)? onTransposed,
  Widget Function(Widget template)? around,
}){
  final ScrollController scrollController = ScrollController();
  addTearDown(scrollController.dispose);
  final Widget template = SongWidgetTemplate(
    song,
    testSettings,
    scrollController: scrollController,
    onMinusTap: minusEnabled? onMinusTap ?? (resizable? _noSize: null): null,
    onPlusTap: onPlusTap ?? (resizable? _noSize: null),
    onMinusAndPlusTap: onMinusAndPlusTap,
    onTextSizeChanged: onTextSizeChanged,
    transposeOnChordTap: transposeOnChordTap,
    onTransposed: onTransposed,
  );
  return tester.pumpWidget(HarcAppSongBook(
    Builder(builder: (context) => MaterialApp(theme: const ColorPackSimple().themeData(context), home: Material(
      child: around?.call(template) ?? template,
    ))),
    testSettings,
  ));
}

/// Wąski ekran telefonu. Czcionka testowa ma kwadratowe litery — napisy
/// się nie mieszczą, więc błędy przepełnienia są pomijane.
void phoneView(WidgetTester tester){
  tester.view.physicalSize = const Size(400, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final onError = FlutterError.onError;
  FlutterError.onError = (details){
    if(!details.exceptionAsString().contains('overflowed')) onError?.call(details);
  };
  addTearDown(() => FlutterError.onError = onError);
}

void chordsTrailing(bool trailing){
  testSettings.chordsTrailing = trailing;
  addTearDown(() => testSettings.chordsTrailing = false);
}

SongWidgetTemplateState template(WidgetTester tester) =>
    tester.state<SongWidgetTemplateState>(find.byType(SongWidgetTemplate));

double fontSize(WidgetTester tester) => template(tester).textSizeProvider.value;

Finder sizeBar() => find.byIcon(MdiIcons.plus);

/// Lewy brzeg słów [lyrics] na ekranie.
double textLeft(WidgetTester tester, String lyrics) => tester.getTopLeft(find.text(lyrics)).dx;

double snap(double size) => (size/TextSizeProvider.fontSizeStep).round()*TextSizeProvider.fontSizeStep;

/// Ile zostało do schowania paska: 1 — pełne kółko.
double ring(WidgetTester tester) => tester.widget<CircularProgressIndicator>(find.byType(CircularProgressIndicator)).value!;

/// Krycie kółka w tej klatce.
double ringOpacity(WidgetTester tester) => tester.widget<FadeTransition>(find.descendant(
  of: find.byType(AnimatedOpacity),
  matching: find.byType(FadeTransition),
).first).opacity.value;

/// Szczypanie stojącym palcem i drugim, który jedzie o [steps]×[step].
/// [check] po każdym kroku. Zwraca palce i ostatnią pozycję ruchomego.
Future<(TestGesture, TestGesture, Offset)> stillAndMoving(WidgetTester tester, Offset still, Offset moving, {
  int steps = 5,
  Offset step = const Offset(4, 0),
  void Function(Offset moving)? check,
}) async {
  final TestGesture a = await tester.startGesture(still, pointer: 1);
  final TestGesture b = await tester.startGesture(moving, pointer: 2);
  await tester.pump();
  for(int i = 1; i <= steps; i++){
    moving += step;
    await b.moveTo(moving);
    await tester.pump();
    check?.call(moving);
  }
  return (a, b, moving);
}

/// Środek widocznej części tekstu i chwytów — tylko tam się szczypie
/// ([SongTextPinchArea]).
Offset pinchCenter(WidgetTester tester) =>
    tester.getRect(find.byType(SongTextPinchArea)).intersect(tester.getRect(find.byType(SongWidgetTemplate))).center;

/// Dwa palce ([pointer] i następny) na środku tekstu, [half] od środka.
Future<(TestGesture, TestGesture)> twoFingers(WidgetTester tester, {double half = 60, int pointer = 1}) async {
  final Offset center = pinchCenter(tester);
  final TestGesture a = await tester.startGesture(center - Offset(half, 0), pointer: pointer);
  final TestGesture b = await tester.startGesture(center + Offset(half, 0), pointer: pointer + 1);
  await tester.pump();
  return (a, b);
}

/// Rozsuwa palce [a] i [b] (startujące [half] od środka) do [factor] razy
/// początkowej odległości, w [steps] krokach; [shift] — przesunięcie obu palców.
Future<void> spread(WidgetTester tester, TestGesture a, TestGesture b, double factor, {double half = 60, Offset shift = Offset.zero, int steps = 2}) async {
  final Offset center = pinchCenter(tester);
  for(int i = 1; i <= steps; i++){
    final double d = half*(1 + (factor - 1)*i/steps);
    await a.moveTo(center - Offset(d, 0) + shift*(i/steps));
    await b.moveTo(center + Offset(d, 0) + shift*(i/steps));
    await tester.pump();
  }
}

/// Do końca przejścia paska rozmiaru — bez czekania na odliczanie do jego
/// schowania (`pumpAndSettle` doczekałby końca odliczania).
Future<void> settleBar(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

/// Do całkowitego zniknięcia paska po zakończeniu odliczania — większy krok
/// niż domyślne 100 ms w `pumpAndSettle`, więc znacznie mniej klatek.
Future<void> settleHidden(WidgetTester tester) =>
    tester.pumpAndSettle(const Duration(milliseconds: 500));

/// Całe szczypanie: odległość palców razy [factor].
Future<void> pinch(WidgetTester tester, double factor) async {
  final (a, b) = await twoFingers(tester);
  await spread(tester, a, b, factor);
  await a.up();
  await b.up();
  await settleBar(tester);
}

/// Do końca przejść paska tonacji (i przewijania do niego) bez czekania, aż
/// pasek schowa się sam — `pumpAndSettle` doczekałby końca odliczania.
Future<void> settleKeyBar(WidgetTester tester) async {
  for(int i = 0; i < 12; i++) await tester.pump(const Duration(milliseconds: 100));
}

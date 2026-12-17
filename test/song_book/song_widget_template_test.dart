import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/chords/model/instrument.dart';
import 'package:harcapp_core/comm_classes/color_pack.dart';
import 'package:harcapp_core/song_book/playback/autoplay_mode.dart';
import 'package:harcapp_core/song_book/providers.dart';
import 'package:harcapp_core/song_book/settings.dart';
import 'package:harcapp_core/song_book/song.dart';
import 'package:harcapp_core/song_book/song_book.dart';
import 'package:harcapp_core/song_book/widgets/song_widget_template.dart';
import 'package:harcapp_core/values/dimen.dart';

class _Settings extends SongBookSettingsTemplate{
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

DisplayedSong _song(String text) => DisplayedSong(Song.fromMap('own_1', {
  'title': 'Piosenka',
  'parts': [{'text': text, 'chords': 'a', 'shift': false}],
}));

void main(){

  final _Settings settings = _Settings();

  Future<void> pump(WidgetTester tester, DisplayedSong song, {
    void Function(BuildContext, bool)? onMinusTap,
    void Function(BuildContext, bool)? onPlusTap,
    List<bool>? pinches,
    void Function(TextSizeProvider)? onChordsTap,
    void Function(TextSizeProvider)? onChordsLongPress,
  }) => tester.pumpWidget(HarcAppSongBook(
    Builder(builder: (context) => MaterialApp(theme: const ColorPackSimple().themeData(context), home: Material(child: NotificationListener<SongPinchNotification>(
      onNotification: (n){ pinches?.add(n.pinching); return true; },
      child: SongWidgetTemplate(
      song,
      settings,
      scrollController: ScrollController(),
      onMinusTap: onMinusTap,
      onPlusTap: onPlusTap,
      onChordsTap: onChordsTap,
      onChordsLongPress: onChordsLongPress,
    ))))),
    settings,
  ));

  double fontSize(WidgetTester tester) =>
      tester.state<SongWidgetTemplateState>(find.byType(SongWidgetTemplate)).textSizeProvider.value;

  /// Szczypanie dwoma palcami na środku ekranu: odległość palców razy [factor].
  Future<void> pinch(WidgetTester tester, double factor) async {
    final Offset center = tester.getCenter(find.byType(SongWidgetTemplate));
    const double half = 60;
    final TestGesture a = await tester.startGesture(center - const Offset(half, 0), pointer: 1);
    final TestGesture b = await tester.startGesture(center + const Offset(half, 0), pointer: 2);
    await tester.pump();
    for(int i = 1; i <= 5; i++){
      final double d = half*(1 + (factor - 1)*i/5);
      await a.moveTo(center - Offset(d, 0));
      await b.moveTo(center + Offset(d, 0));
      await tester.pump();
    }
    await a.up();
    await b.up();
    await tester.pumpAndSettle();
  }

  testWidgets('nowa wersja tej samej piosenki: rozmiar tekstu liczony od nowa', (tester) async {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await pump(tester, _song('Krótki wers'));
    await tester.pumpAndSettle();
    tester.takeException();
    final double short = fontSize(tester);

    // Ten sam widżet, nowa piosenka z wersem, który się nie zmieści.
    await pump(tester, _song('Bardzo długi wers piosenki, który na wąskim ekranie musi zmniejszyć czcionkę'));
    await tester.pumpAndSettle();
    tester.takeException();
    expect(fontSize(tester), lessThan(short));

    await pump(tester, _song('Krótki wers'));
    await tester.pumpAndSettle();
    tester.takeException();
    expect(fontSize(tester), short);
  });

  testWidgets('rozmiar z przycisków -/+ przeżywa przeliczenie (np. po transpozycji)', (tester) async {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    // Czcionka testowa ma kwadratowe litery — napisy się nie mieszczą.
    final onError = FlutterError.onError;
    FlutterError.onError = (details){
      if(!details.exceptionAsString().contains('overflowed')) onError?.call(details);
    };

    final List<bool> minus = [];
    final List<bool> plus = [];
    final DisplayedSong song = _song('Krótki wers');
    await pump(tester, song, onMinusTap: (_, changed) => minus.add(changed), onPlusTap: (_, changed) => plus.add(changed));
    await tester.pumpAndSettle();
    final SongWidgetTemplateState state = tester.state(find.byType(SongWidgetTemplate));
    final double initial = fontSize(tester);

    // Pasek rozmiaru pokazuje szczypanie (bez zmiany rozmiaru).
    await pinch(tester, 1);
    expect(minus, isEmpty);
    expect(plus, isEmpty);
    await tester.tap(find.byIcon(MdiIcons.minus));
    await tester.tap(find.byIcon(MdiIcons.minus));
    await tester.pump();
    expect(minus, [true, true]);
    expect(fontSize(tester), initial - 2*TextSizeProvider.fontSizeStep);

    state.textSizeProvider.recalculate(song, chordsVisible: true);
    expect(fontSize(tester), initial - 2*TextSizeProvider.fontSizeStep);

    await tester.tap(find.byIcon(MdiIcons.plus));
    await tester.pump();
    expect(plus, [true]);
    expect(fontSize(tester), initial - TextSizeProvider.fontSizeStep);

    state.textSizeProvider.recalculate(song, chordsVisible: true);
    expect(fontSize(tester), initial - TextSizeProvider.fontSizeStep);

    // Po 6 s pasek rozmiaru chowa się sam.
    await tester.pump(const Duration(seconds: 6));
    FlutterError.onError = onError;
  });

  testWidgets('szczypanie: rozsunięcie powiększa, zsunięcie zmniejsza; pasek z rozmiarem', (tester) async {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final onError = FlutterError.onError;
    FlutterError.onError = (details){
      if(!details.exceptionAsString().contains('overflowed')) onError?.call(details);
    };

    final List<bool> minus = [];
    final List<bool> plus = [];
    await pump(tester, _song('Wers'), onMinusTap: (_, changed) => minus.add(changed), onPlusTap: (_, changed) => plus.add(changed));
    await tester.pumpAndSettle();
    final double initial = fontSize(tester);

    await pinch(tester, 1.2);
    final double bigger = fontSize(tester);
    expect(bigger, greaterThan(initial));
    expect(bigger % TextSizeProvider.fontSizeStep, 0);
    expect(plus, [true], reason: 'gospodarz dowiaduje się raz, po geście');
    expect(find.byIcon(MdiIcons.plus), findsOneWidget);
    final String label = bigger == bigger.roundToDouble()? '${bigger.round()}': bigger.toStringAsFixed(1).replaceAll('.', ',');
    expect(find.text(label), findsOneWidget);

    await pinch(tester, 0.6);
    expect(fontSize(tester), lessThan(bigger));
    expect(minus, [true]);

    // Daleko poza granice — w granicach.
    await pinch(tester, 0.05);
    expect(fontSize(tester), Dimen.textSizeLimit);

    await tester.pump(const Duration(seconds: 6));
    FlutterError.onError = onError;
  });

  testWidgets('na komputerze bez szczypania: przycisk „Aa” otwiera pasek rozmiaru', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final onError = FlutterError.onError;
    FlutterError.onError = (details){
      if(!details.exceptionAsString().contains('overflowed')) onError?.call(details);
    };

    await pump(tester, _song('Wers'), onMinusTap: (_, _){}, onPlusTap: (_, _){});
    await tester.pumpAndSettle();
    await tester.tap(find.byType(TextSizeIcon));
    await tester.pumpAndSettle();
    expect(find.byIcon(MdiIcons.plus), findsOneWidget);

    await tester.pump(const Duration(seconds: 6));
    FlutterError.onError = onError;
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('na telefonie bez przycisku „Aa” (szczypanie)', (tester) async {
    await pump(tester, _song('Wers'));
    await tester.pumpAndSettle();
    expect(find.byType(TextSizeIcon), findsNothing);
  });

  testWidgets('szczypanie: sygnał początku i końca dla gospodarza; × zamyka pasek rozmiaru', (tester) async {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final onError = FlutterError.onError;
    FlutterError.onError = (details){
      if(!details.exceptionAsString().contains('overflowed')) onError?.call(details);
    };

    final List<bool> pinches = [];
    await pump(tester, _song('Wers'), onMinusTap: (_, _){}, onPlusTap: (_, _){}, pinches: pinches);
    await tester.pumpAndSettle();

    await pinch(tester, 1.2);
    expect(pinches, [true, false]);
    expect(find.byIcon(MdiIcons.plus), findsOneWidget);

    await tester.tap(find.byIcon(MdiIcons.close));
    await tester.pumpAndSettle();
    expect(find.byIcon(MdiIcons.plus), findsNothing);

    await tester.pump(const Duration(seconds: 6));
    FlutterError.onError = onError;
  });


  testWidgets('drugi palec blokuje przytrzymanie i dotknięcie pod palcem, który stoi', (tester) async {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final onError = FlutterError.onError;
    FlutterError.onError = (details){
      if(!details.exceptionAsString().contains('overflowed')) onError?.call(details);
    };

    int taps = 0;
    int longPresses = 0;
    await pump(tester, _song('Wers'),
      onMinusTap: (_, _){}, onPlusTap: (_, _){},
      onChordsTap: (_) => taps++,
      onChordsLongPress: (_) => longPresses++,
    );
    await tester.pumpAndSettle();
    final Offset chords = tester.getCenter(find.text('a'));

    // Jeden palec: dotknięcie i przytrzymanie działają.
    await tester.tapAt(chords);
    await tester.longPressAt(chords);
    await tester.pumpAndSettle();
    expect((taps, longPresses), (1, 1));

    // Dwa palce, rusza się tylko drugi: ani przytrzymania, ani dotknięcia.
    final TestGesture still = await tester.startGesture(chords, pointer: 11);
    final TestGesture moving = await tester.startGesture(chords + const Offset(0, 100), pointer: 12);
    await tester.pump();
    for(int i = 1; i <= 5; i++){
      await moving.moveBy(const Offset(0, 20));
      await tester.pump(const Duration(milliseconds: 200));
    }
    await moving.up();
    await still.up();
    await tester.pumpAndSettle();
    expect((taps, longPresses), (1, 1));

    await tester.pump(const Duration(seconds: 6));
    FlutterError.onError = onError;
  });

}

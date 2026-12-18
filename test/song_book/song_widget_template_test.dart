import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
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
    void Function(BuildContext)? onTextSizeChanged,
    void Function(TextSizeProvider)? onChordsTap,
    void Function(TextSizeProvider)? onChordsLongPress,
    Widget Function(Widget template)? around,
  }){
    final Widget template = SongWidgetTemplate(
      song,
      settings,
      scrollController: ScrollController(),
      onMinusTap: onMinusTap,
      onPlusTap: onPlusTap,
      onTextSizeChanged: onTextSizeChanged,
      onChordsTap: onChordsTap,
      onChordsLongPress: onChordsLongPress,
    );
    return tester.pumpWidget(HarcAppSongBook(
      Builder(builder: (context) => MaterialApp(theme: const ColorPackSimple().themeData(context), home: Material(
        child: around?.call(template) ?? template,
      ))),
      settings,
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

  double fontSize(WidgetTester tester) =>
      tester.state<SongWidgetTemplateState>(find.byType(SongWidgetTemplate)).textSizeProvider.value;

  Finder sizeBar() => find.byIcon(MdiIcons.plus);

  SongWidgetTemplateState template(WidgetTester tester) =>
      tester.state<SongWidgetTemplateState>(find.byType(SongWidgetTemplate));

  /// Pole treści (słowa i chwyty).
  RenderBox contentBox(WidgetTester tester) =>
      template(tester).contentCardsKey.currentContext!.findRenderObject() as RenderBox;

  /// Odstęp tekstu od brzegów pola treści (margines i wypełnienie).
  const double textInset = Dimen.defMarg;

  /// Lewy brzeg tekstu na ekranie.
  double textLeft(WidgetTester tester) => contentBox(tester).localToGlobal(Offset.zero).dx + textInset;

  double snap(double size) => (size/TextSizeProvider.fontSizeStep).round()*TextSizeProvider.fontSizeStep;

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

  /// Dwa palce na środku ekranu, [half] od środka.
  Future<(TestGesture, TestGesture)> twoFingers(WidgetTester tester, {double half = 60}) async {
    final Offset center = tester.getCenter(find.byType(SongWidgetTemplate));
    final TestGesture a = await tester.startGesture(center - Offset(half, 0), pointer: 1);
    final TestGesture b = await tester.startGesture(center + Offset(half, 0), pointer: 2);
    await tester.pump();
    return (a, b);
  }

  /// Rozsuwa palce [a] i [b] (startujące [half] od środka) do [factor] razy
  /// początkowej odległości, w 5 krokach; [shift] — przesunięcie obu palców.
  Future<void> spread(WidgetTester tester, TestGesture a, TestGesture b, double factor, {double half = 60, Offset shift = Offset.zero}) async {
    final Offset center = tester.getCenter(find.byType(SongWidgetTemplate));
    for(int i = 1; i <= 5; i++){
      final double d = half*(1 + (factor - 1)*i/5);
      await a.moveTo(center - Offset(d, 0) + shift*(i/5));
      await b.moveTo(center + Offset(d, 0) + shift*(i/5));
      await tester.pump();
    }
  }

  /// Do końca przejścia paska rozmiaru — bez czekania na odliczanie do jego
  /// schowania (`pumpAndSettle` doczekałby końca odliczania).
  Future<void> settleBar(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  /// Całe szczypanie: odległość palców razy [factor].
  Future<void> pinch(WidgetTester tester, double factor) async {
    final (a, b) = await twoFingers(tester);
    await spread(tester, a, b, factor);
    await a.up();
    await b.up();
    await settleBar(tester);
  }

  test('textSizeLabel: „18”, „18,5”, bez śmieci zmiennoprzecinkowych', (){
    expect(SongWidgetTemplate.textSizeLabel(18), '18');
    expect(SongWidgetTemplate.textSizeLabel(18.5), '18,5');
    expect(SongWidgetTemplate.textSizeLabel(17.99999999), '18');
    expect(SongWidgetTemplate.textSizeLabel(14.500000000000002), '14,5');
  });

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
    phoneView(tester);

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
  });

  testWidgets('szczypanie: rozsunięcie powiększa, zsunięcie zmniejsza; pasek z rozmiarem', (tester) async {
    phoneView(tester);

    final List<bool> minus = [];
    final List<bool> plus = [];
    int changes = 0;
    await pump(tester, _song('Wers'),
      onMinusTap: (_, changed) => minus.add(changed),
      onPlusTap: (_, changed) => plus.add(changed),
      onTextSizeChanged: (_) => changes++,
    );
    await tester.pumpAndSettle();
    final double initial = fontSize(tester);

    await pinch(tester, 1.2);
    final double bigger = fontSize(tester);
    expect(bigger, greaterThan(initial));
    expect(bigger % TextSizeProvider.fontSizeStep, 0);
    expect(changes, 1, reason: 'gospodarz dowiaduje się raz, po geście');
    expect(sizeBar(), findsOneWidget);
    expect(find.text(SongWidgetTemplate.textSizeLabel(bigger)), findsOneWidget);

    // Bez zmiany rozmiaru — bez sygnału.
    await pinch(tester, 1);
    expect(changes, 1);

    await pinch(tester, 0.6);
    expect(fontSize(tester), lessThan(bigger));
    expect(changes, 2);

    // Daleko poza granice — w granicach: ruchomy palec pod lewy brzeg
    // tekstu i daleko od niego.
    final double y = tester.getCenter(find.byType(SongWidgetTemplate)).dy;
    Future<void> drag(double from, double to) async {
      final (a, b, _) = await stillAndMoving(tester, Offset(10, y), Offset(from, y), step: Offset((to - from)/5, 0));
      await a.up();
      await b.up();
      await settleBar(tester);
    }
    await drag(300, 20);
    expect(fontSize(tester), Dimen.textSizeLimit);
    await drag(60, 390);
    expect(fontSize(tester), TextSizeProvider.maxFontSize);

    // Szczypanie to nie przyciski.
    expect(minus, isEmpty);
    expect(plus, isEmpty);
  });

  testWidgets('pasek rozmiaru: widoczny przez całe szczypanie, znika 5 s po nim', (tester) async {
    phoneView(tester);
    await pump(tester, _song('Wers'), onMinusTap: (_, _){}, onPlusTap: (_, _){});
    await tester.pumpAndSettle();

    final (a, b) = await twoFingers(tester);
    await tester.pumpAndSettle();
    expect(sizeBar(), findsOneWidget);
    await tester.pump(const Duration(seconds: 6));
    expect(sizeBar(), findsOneWidget);

    await a.up();
    await b.up();
    await tester.pump();
    await tester.pump(const Duration(seconds: 4));
    expect(sizeBar(), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(sizeBar(), findsNothing);
  });

  testWidgets('pasek rozmiaru: −/+ odracza znikanie o pełne 5 s', (tester) async {
    phoneView(tester);
    await pump(tester, _song('Wers'), onMinusTap: (_, _){}, onPlusTap: (_, _){});
    await tester.pumpAndSettle();

    await pinch(tester, 1);
    await tester.pump(const Duration(seconds: 4));
    await tester.tap(find.byIcon(MdiIcons.minus));
    await tester.pump(const Duration(seconds: 4));
    expect(sizeBar(), findsOneWidget);
    await tester.tap(find.byIcon(MdiIcons.plus));
    await tester.pump(const Duration(seconds: 4));
    expect(sizeBar(), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(sizeBar(), findsNothing);
  });

  testWidgets('usunięcie z drzewa po szczypaniu, przed zniknięciem paska — bez błędów', (tester) async {
    phoneView(tester);
    await pump(tester, _song('Wers'), onMinusTap: (_, _){}, onPlusTap: (_, _){});
    await tester.pumpAndSettle();

    await pinch(tester, 1.2);
    await tester.pump(const Duration(seconds: 1));
    expect(sizeBar(), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
    expect(tester.takeException(), isNull);
  });

  testWidgets('na komputerze bez szczypania: przycisk „Aa” otwiera pasek rozmiaru', (tester) async {
    phoneView(tester);
    int changes = 0;
    await pump(tester, _song('Wers'), onMinusTap: (_, _){}, onPlusTap: (_, _){}, onTextSizeChanged: (_) => changes++);
    await tester.pumpAndSettle();
    final double initial = fontSize(tester);

    await pinch(tester, 1.5);
    expect((fontSize(tester), changes), (initial, 0));
    expect(sizeBar(), findsNothing);

    await tester.tap(find.byType(TextSizeIcon));
    await settleBar(tester);
    expect(sizeBar(), findsOneWidget);
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  testWidgets('na telefonie bez przycisku „Aa” (szczypanie)', (tester) async {
    await pump(tester, _song('Wers'));
    await tester.pumpAndSettle();
    expect(find.byType(TextSizeIcon), findsNothing);
  });

  testWidgets('bez -/+ (rozmiar zablokowany) szczypanie nic nie robi', (tester) async {
    phoneView(tester);
    int changes = 0;
    await pump(tester, _song('Wers'), onTextSizeChanged: (_) => changes++);
    await tester.pumpAndSettle();
    final double initial = fontSize(tester);

    await pinch(tester, 1.5);
    expect((fontSize(tester), changes), (initial, 0));
    expect(sizeBar(), findsNothing);
  });

  testWidgets('kółko wokół × odlicza do schowania paska; przy szczypaniu ukryte', (tester) async {
    phoneView(tester);
    await pump(tester, _song('Wers'), onMinusTap: (_, _){}, onPlusTap: (_, _){});
    await tester.pumpAndSettle();
    double ring() => tester.widget<CircularProgressIndicator>(find.byType(CircularProgressIndicator)).value!;
    double ringOpacity() => tester.widget<AnimatedOpacity>(find.ancestor(
      of: find.byType(CircularProgressIndicator),
      matching: find.byType(AnimatedOpacity),
    ).first).opacity;

    var (a, b) = await twoFingers(tester);
    await settleBar(tester);
    expect((ring(), ringOpacity()), (1, 0));
    await tester.pump(const Duration(seconds: 3));
    expect((ring(), ringOpacity()), (1, 0), reason: 'w trakcie szczypania nie odlicza i go nie ma');

    await a.up();
    await b.up();
    await tester.pump();
    expect(ringOpacity(), 1, reason: 'po puszczeniu się pojawia');
    await tester.pump(const Duration(milliseconds: 2500));
    expect(ring(), closeTo(0.5, 0.05));

    // Kolejne szczypanie w trakcie odliczania: doładowanie do pełna, potem
    // znika; po puszczeniu od nowa.
    (a, b) = await twoFingers(tester);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(ringOpacity(), 1);
    expect(ring(), allOf(greaterThan(0.5), lessThan(1)));
    await tester.pump(const Duration(milliseconds: 200));
    expect((ring(), ringOpacity()), (1, 0));
    await a.up();
    await b.up();
    await tester.pump();
    expect(ringOpacity(), 1);

    // −/+: szybkie „doładowanie” do pełna, potem odliczanie od nowa.
    await tester.pump(const Duration(milliseconds: 2500));
    final double before = ring();
    await tester.tap(find.byIcon(MdiIcons.plus));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(ring(), allOf(greaterThan(before), lessThan(1)));
    await tester.pump(const Duration(milliseconds: 150));
    expect(ring(), closeTo(1, 0.01), reason: '−/+ zaczyna odliczanie od nowa');
    await tester.pumpAndSettle();
    expect(sizeBar(), findsNothing);
  });

  testWidgets('× zamyka pasek rozmiaru', (tester) async {
    phoneView(tester);
    await pump(tester, _song('Wers'), onMinusTap: (_, _){}, onPlusTap: (_, _){});
    await tester.pumpAndSettle();

    await pinch(tester, 1.2);
    expect(sizeBar(), findsOneWidget);

    await tester.tap(find.byIcon(MdiIcons.close));
    await tester.pumpAndSettle();
    expect(sizeBar(), findsNothing);
  });

  testWidgets('trzeci palec i puszczenie jednego z pary: rozmiar bez skoku', (tester) async {
    phoneView(tester);
    int changes = 0;
    await pump(tester, _song('Wers'), onMinusTap: (_, _){}, onPlusTap: (_, _){}, onTextSizeChanged: (_) => changes++);
    await tester.pumpAndSettle();
    final Offset center = tester.getCenter(find.byType(SongWidgetTemplate));

    final double initial = fontSize(tester);
    final (a, b) = await twoFingers(tester);
    await spread(tester, a, b, 1.2);
    final double pinched = fontSize(tester);
    expect(pinched, greaterThan(initial));

    // Trzeci palec daleko od pary — para i rozmiar bez zmian.
    final TestGesture c = await tester.startGesture(center + const Offset(0, 300), pointer: 3);
    await tester.pump();
    expect(fontSize(tester), pinched);

    // Puszczony palec z pary: nowa para (a, c) startuje od obecnego rozmiaru.
    await b.up();
    await c.moveBy(const Offset(0, 1));
    await tester.pump();
    expect(fontSize(tester), pinched);

    // I dalej szczypie: c (dalej od lewego brzegu) w prawo powiększa.
    await c.moveBy(const Offset(60, 0));
    await tester.pump();
    final double last = fontSize(tester);
    expect(last, greaterThan(pinched));

    await a.up();
    await c.up();
    await tester.pumpAndSettle();
    expect(fontSize(tester), last);
    expect(changes, 1);
  });

  testWidgets('przerwane szczypanie (cancel) kończy gest jak puszczenie', (tester) async {
    phoneView(tester);
    int changes = 0;
    await pump(tester, _song('Wers'), onMinusTap: (_, _){}, onPlusTap: (_, _){}, onTextSizeChanged: (_) => changes++);
    await tester.pumpAndSettle();
    final double initial = fontSize(tester);

    final (a, b) = await twoFingers(tester);
    await spread(tester, a, b, 1.2);
    await a.cancel();
    await b.cancel();
    await tester.pump();
    expect(fontSize(tester), greaterThan(initial));
    expect(changes, 1);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(sizeBar(), findsNothing);
  });

  testWidgets('usunięcie z drzewa w trakcie szczypania — bez błędów', (tester) async {
    phoneView(tester);
    int changes = 0;
    await pump(tester, _song('Wers'), onMinusTap: (_, _){}, onPlusTap: (_, _){}, onTextSizeChanged: (_) => changes++);
    await tester.pumpAndSettle();

    final (a, b) = await twoFingers(tester);
    await spread(tester, a, b, 1.2);
    await tester.pumpWidget(const SizedBox());
    await a.up();
    await b.up();
    await tester.pump(const Duration(seconds: 6));
    expect(tester.takeException(), isNull);
    expect(changes, 0);
  });

  testWidgets('szczypanie na stronach (PageView) z długim tekstem: ani strona, ani tekst się nie przesuwają', (tester) async {
    phoneView(tester);
    final PageController pages = PageController();
    addTearDown(pages.dispose);
    await pump(tester, _song(List.generate(120, (i) => 'Wers $i').join('\n')),
      onMinusTap: (_, _){}, onPlusTap: (_, _){},
      around: (template) => PageView(controller: pages, children: [template, const SizedBox()]),
    );
    await tester.pumpAndSettle();
    final Offset center = tester.getCenter(find.byType(SongWidgetTemplate));
    final double initial = fontSize(tester);
    final ScrollPosition text = tester.state<ScrollableState>(find.descendant(
      of: find.byType(SongWidgetTemplate),
      matching: find.byType(Scrollable),
    ).first).position;

    // Szczypanie z przesunięciem obu palców w lewo: ani strona, ani tekst.
    final (a, b) = await twoFingers(tester, half: 40);
    await spread(tester, a, b, 3, half: 40, shift: const Offset(-60, 0));
    expect(fontSize(tester), greaterThan(initial));
    expect(pages.page, 0);
    expect(text.pixels, 0);

    // Oba palce w górę bez zmiany rozstawu: ani rozmiar, ani tekst.
    final double size = fontSize(tester);
    final double pixels = text.pixels;
    for(int i = 1; i <= 5; i++){
      await a.moveBy(const Offset(0, -15));
      await b.moveBy(const Offset(0, -15));
      await tester.pump();
    }
    expect((fontSize(tester), text.pixels, pages.page), (size, pixels, 0));
    await a.up();
    await b.up();
    await tester.pumpAndSettle();
    expect((fontSize(tester), text.pixels, pages.page), (size, pixels, 0));

    // Jeden palec przewija tekst i przesuwa strony.
    await tester.dragFrom(center, const Offset(0, -150));
    await tester.pumpAndSettle();
    expect(text.pixels, greaterThan(0));
    await tester.dragFrom(center, const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect(pages.page, 1);
  });

  test('pinchTextScale: z rozstawu w poziomie względem palca dalszego od lewego brzegu; prawie pionowo — z pionu', (){
    double scale((Offset, Offset) start, (Offset, Offset) now) =>
        SongWidgetTemplateState.pinchTextScale(start: start, now: now, textLeft: 10);
    // Dalszy palec z 110 na 160: (160 − 10)/(110 − 10); kolejność palców bez znaczenia.
    expect(scale((const Offset(50, 0), const Offset(110, 0)), (const Offset(50, 0), const Offset(160, 0))), 1.5);
    expect(scale((const Offset(110, 0), const Offset(50, 0)), (const Offset(160, 0), const Offset(50, 0))), 1.5);
    // Stoi dalszy, bliższy jedzie od niego o 30: rozstaw rośnie jak przy
    // dalszym jadącym o 30 — (140 − 10)/(110 − 10).
    expect(scale((const Offset(50, 0), const Offset(110, 0)), (const Offset(20, 0), const Offset(110, 0))), closeTo(1.3, 1e-9));
    // Oba w tę samą stronę (rozstaw bez zmian) — bez zmiany.
    expect(scale((const Offset(50, 0), const Offset(110, 0)), (const Offset(90, 5), const Offset(150, 5))), 1);
    // W poziomie bliżej niż 40 px — odległość w pionie.
    expect(scale((const Offset(100, 0), const Offset(120, 100)), (const Offset(100, 0), const Offset(300, 150))), 1.5);
    // Palce w jednym miejscu (w obu osiach blisko) — odległość palców.
    expect(scale((const Offset(100, 0), const Offset(110, 0)), (const Offset(100, 0), const Offset(130, 0))), 3);
    // Za lewy brzeg — nie poniżej 0.
    expect(scale((const Offset(50, 0), const Offset(110, 0)), (const Offset(50, 0), const Offset(0, 0))), 0);
  });

  testWidgets('szczypanie: stojący palec i ruchomy w poziomie — rozmiar co klatkę, litera zostaje pod ruchomym palcem', (tester) async {
    phoneView(tester);
    int changes = 0;
    const String lyrics = 'Wers pierwszy';
    await pump(tester, _song(lyrics), onMinusTap: (_, _){}, onPlusTap: (_, _){}, onTextSizeChanged: (_) => changes++);
    await tester.pumpAndSettle();
    final double initial = fontSize(tester);
    final double left = textLeft(tester);
    final RenderParagraph paragraph = tester.renderObject<RenderParagraph>(find.text(lyrics));

    final Offset center = tester.getCenter(find.byKey(template(tester).contentCardsKey));
    final Offset start = Offset(200, center.dy);
    final TextPosition letter = paragraph.getPositionForOffset(paragraph.globalToLocal(start));
    expect(letter.offset, inExclusiveRange(0, lyrics.length));

    final (a, b, moving) = await stillAndMoving(tester, start - const Offset(80, 0), start, steps: 8, step: const Offset(5, 0), check: (moving){
      expect(fontSize(tester), snap(initial*(moving.dx - left)/(start.dx - left)), reason: 'rozmiar w trakcie gestu');
    });
    expect(fontSize(tester), greaterThan(initial));

    // Ta sama litera pod ruchomym palcem (z dokładnością do kroku rozmiaru).
    final double letterLeft = paragraph.localToGlobal(paragraph.getOffsetForCaret(letter, Rect.zero)).dx;
    expect(moving.dx, inInclusiveRange(letterLeft - 5, letterLeft + fontSize(tester) + 5));
    expect(textLeft(tester), left, reason: 'tekst się nie przesuwa');

    await a.up();
    await b.up();
    await tester.pumpAndSettle();
    expect(changes, 1);
  });

  testWidgets('szczypanie palcami jeden nad drugim: rozmiar z odległości w pionie', (tester) async {
    phoneView(tester);
    await pump(tester, _song('Wers'), onMinusTap: (_, _){}, onPlusTap: (_, _){});
    await tester.pumpAndSettle();
    final double initial = fontSize(tester);
    final Offset center = tester.getCenter(find.byType(SongWidgetTemplate));

    // Odległość w pionie 60 → 72.
    final (a, b, _) = await stillAndMoving(tester, center, center + const Offset(10, 60), steps: 4, step: const Offset(0, 3));
    expect(fontSize(tester), snap(initial*1.2));
    expect(fontSize(tester), lessThan(TextSizeProvider.maxFontSize));
    await a.up();
    await b.up();
    await tester.pumpAndSettle();
    expect(fontSize(tester), snap(initial*1.2));
  });

  testWidgets('szczypanie nie przewija tekstu — strona stoi', (tester) async {
    phoneView(tester);
    await pump(tester, _song(List.generate(120, (i) => 'Wers $i').join('\n')), onMinusTap: (_, _){}, onPlusTap: (_, _){});
    await tester.pumpAndSettle();
    final ScrollPosition text = tester.state<ScrollableState>(find.descendant(
      of: find.byType(SongWidgetTemplate),
      matching: find.byType(Scrollable),
    ).first).position;
    text.jumpTo(300);
    await tester.pump();
    final double initial = fontSize(tester);

    final Offset center = tester.getCenter(find.byType(SongWidgetTemplate));
    final (a, b) = await twoFingers(tester, half: 50);
    for(final double half in [56.0, 62, 68, 74, 80, 70, 60, 50, 44]){
      await a.moveTo(center - Offset(half, 0));
      await b.moveTo(center + Offset(half, 0));
      await tester.pump();
      expect(text.pixels, 300);
    }
    expect(fontSize(tester), isNot(initial));
    await a.up();
    await b.up();
    await tester.pumpAndSettle();
    expect(text.pixels, 300);
  });

  testWidgets('szczypanie: stoi palec po prawej, lewy jedzie w lewo — powiększa', (tester) async {
    phoneView(tester);
    await pump(tester, _song('Wers pierwszy'), onMinusTap: (_, _){}, onPlusTap: (_, _){});
    await tester.pumpAndSettle();
    final double initial = fontSize(tester);
    final double left = textLeft(tester);
    final Offset center = tester.getCenter(find.byKey(template(tester).contentCardsKey));
    final Offset still = Offset(250, center.dy);

    // Rozstaw rośnie o 30 — jak przy prawym jadącym o 30 w prawo.
    final (a, b, _) = await stillAndMoving(tester, still, Offset(170, center.dy), steps: 6, step: const Offset(-5, 0));
    expect(fontSize(tester), snap(initial*(still.dx + 30 - left)/(still.dx - left)));
    expect(fontSize(tester), greaterThan(initial));
    await a.up();
    await b.up();
    await tester.pumpAndSettle();
  });

  testWidgets('pasek rozmiaru i przyciski: w obie strony wchodzą z góry, wychodzą w dół', (tester) async {
    phoneView(tester);
    await pump(tester, _song('Wers'), onMinusTap: (_, _){}, onPlusTap: (_, _){});
    await tester.pumpAndSettle();
    final Finder bar = find.byKey(const ValueKey('sizeBar'));
    final Finder buttons = find.byKey(const ValueKey('buttons'));
    double top(Finder finder) => tester.getTopLeft(finder).dy;
    double opacity(Finder finder) => tester.widget<FadeTransition>(find.ancestor(of: finder, matching: find.byType(FadeTransition)).first).opacity.value;
    final double rest = top(buttons);

    /// W połowie przejścia: [incoming] nad swoim miejscem, [outgoing] pod nim,
    /// oba w trakcie pojawiania/gaśnięcia i oba jadą w dół.
    Future<void> expectDrop(Finder incoming, Finder outgoing) async {
      await tester.pump(const Duration(milliseconds: 100));
      final (double inTop, double outTop) = (top(incoming), top(outgoing));
      final (double inOpacity, double outOpacity) = (opacity(incoming), opacity(outgoing));
      expect(inTop, lessThan(rest), reason: 'wchodzi z góry');
      expect(outTop, greaterThan(rest), reason: 'wychodzi w dół');
      expect(inOpacity, inExclusiveRange(0, 1));
      expect(outOpacity, inExclusiveRange(0, 1));
      await tester.pump(const Duration(milliseconds: 100));
      expect(top(incoming), greaterThan(inTop));
      expect(top(outgoing), greaterThan(outTop));
      expect(opacity(incoming), greaterThan(inOpacity));
      expect(opacity(outgoing), lessThan(outOpacity));
      await tester.pumpAndSettle();
      expect(top(incoming), rest);
      expect(opacity(incoming), 1);
      expect(outgoing, findsNothing);
    }

    final (a, b) = await twoFingers(tester);
    await expectDrop(bar, buttons);

    await a.up();
    await b.up();
    await tester.pump();
    await tester.tap(find.byIcon(MdiIcons.close));
    await tester.pump();
    await expectDrop(buttons, bar);
  });

  testWidgets('drugi palec blokuje przytrzymanie i dotknięcie pod palcem, który stoi', (tester) async {
    phoneView(tester);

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
  });

}

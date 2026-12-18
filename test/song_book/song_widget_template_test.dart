import 'package:flutter/material.dart';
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

  /// Pole treści (słowa i chwyty); `localToGlobal` uwzględnia powiększenie.
  RenderBox contentBox(WidgetTester tester) =>
      template(tester).contentCardsKey.currentContext!.findRenderObject() as RenderBox;

  void expectNear(Offset actual, Offset expected, {double tolerance = 1}) =>
      expect((actual - expected).distance, lessThan(tolerance), reason: '$actual ≠ $expected');

  /// Szczypanie stojącym palcem i drugim, który jedzie w prawo o [steps]×[step].
  /// [check] po każdym kroku. Zwraca palce i ostatnią pozycję ruchomego.
  Future<(TestGesture, TestGesture, Offset)> stillAndMoving(WidgetTester tester, Offset still, Offset moving, {
    int steps = 5,
    double step = 4,
    void Function(Offset moving)? check,
  }) async {
    final TestGesture a = await tester.startGesture(still, pointer: 1);
    final TestGesture b = await tester.startGesture(moving, pointer: 2);
    await tester.pump();
    for(int i = 1; i <= steps; i++){
      moving += Offset(step, 0);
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

  /// Całe szczypanie: odległość palców razy [factor].
  Future<void> pinch(WidgetTester tester, double factor) async {
    final (a, b) = await twoFingers(tester);
    await spread(tester, a, b, factor);
    await a.up();
    await b.up();
    await tester.pumpAndSettle();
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

    // Daleko poza granice — w granicach.
    await pinch(tester, 0.05);
    expect(fontSize(tester), Dimen.textSizeLimit);
    await pinch(tester, 20);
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
    await tester.pumpAndSettle();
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

    final (a, b) = await twoFingers(tester);
    await spread(tester, a, b, 1.2);
    final double pinched = template(tester).pinchSize!;

    // Trzeci palec daleko od pary — para i rozmiar bez zmian.
    final TestGesture c = await tester.startGesture(center + const Offset(0, 300), pointer: 3);
    await tester.pump();
    expect(template(tester).pinchSize, pinched);

    // Puszczony palec z pary: nowa para (a, c) startuje od obecnej skali.
    await b.up();
    await c.moveBy(const Offset(0, 1));
    await tester.pump();
    expect(template(tester).pinchSize, pinched);

    // I dalej szczypie: rozsunięcie (a, c) powiększa.
    await c.moveBy(const Offset(0, 150));
    await tester.pump();
    final double last = template(tester).pinchSize!;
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

    // Szczypanie z przesunięciem obu palców w lewo i w górę. Po puszczeniu
    // tekst przewija się tylko po to, by wiersz pod palcami został na miejscu.
    final (a, b) = await twoFingers(tester);
    await spread(tester, a, b, 1.2, shift: const Offset(-150, -150));
    expect(text.pixels, 0);
    await a.up();
    await b.up();
    await tester.pumpAndSettle();
    expect(fontSize(tester), greaterThan(initial));
    expect(pages.page, 0);

    // Jeden palec przewija tekst i przesuwa strony.
    await tester.dragFrom(center, const Offset(0, -150));
    await tester.pumpAndSettle();
    expect(text.pixels, greaterThan(0));
    await tester.dragFrom(center, const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect(pages.page, 1);
  });

  testWidgets('szczypanie: treść pod stojącym i ruchomym palcem zostaje pod nimi; rozmiar dopiero po puszczeniu', (tester) async {
    phoneView(tester);
    int changes = 0;
    await pump(tester, _song('Wers\nWers dwa'), onMinusTap: (_, _){}, onPlusTap: (_, _){}, onTextSizeChanged: (_) => changes++);
    await tester.pumpAndSettle();
    final double initial = fontSize(tester);
    int notified = 0;
    template(tester).textSizeProvider.addListener(() => notified++);

    final Offset center = tester.getCenter(find.byKey(template(tester).contentCardsKey));
    final Offset still = center - const Offset(40, 0);
    final RenderBox box = contentBox(tester);
    final Offset underStill = box.globalToLocal(still);
    final Offset underMoving = box.globalToLocal(center + const Offset(40, 0));

    // Odległość palców 80 → 100: skala 1,25.
    final (a, b, _) = await stillAndMoving(tester, still, center + const Offset(40, 0), check: (moving){
      expectNear(box.localToGlobal(underStill), still);
      expectNear(box.localToGlobal(underMoving), moving);
    });
    expect(fontSize(tester), initial, reason: 'w trakcie gestu bez układania tekstu');
    expect(notified, 0);
    expect(template(tester).pinchSize, initial*1.25);

    await a.up();
    await b.up();
    await tester.pump();
    expect(fontSize(tester), initial*1.25);
    expect(notified, 1);
    expect(changes, 1);
    expect(template(tester).pinchSize, isNull);

    // Po dojechaniu treść bez powiększenia: lewy brzeg na swoim miejscu.
    await tester.pumpAndSettle();
    expectNear(box.localToGlobal(const Offset(100, 0)) - box.localToGlobal(Offset.zero), const Offset(100, 0), tolerance: 1e-6);
  });

  testWidgets('szczypanie ponad szerokość: podgląd stoi na największym rozmiarze, treść wraca', (tester) async {
    phoneView(tester);
    int changes = 0;
    await pump(tester, _song('Bardzo długi wers piosenki, który na wąskim ekranie musi zmniejszyć czcionkę'),
      onMinusTap: (_, _){}, onPlusTap: (_, _){}, onTextSizeChanged: (_) => changes++,
    );
    await tester.pumpAndSettle();
    final double initial = fontSize(tester);
    expect(initial, lessThan(TextSizeProvider.defFontSize));
    final RenderBox box = contentBox(tester);
    final Offset origin = box.localToGlobal(Offset.zero);
    double shownScale() => (box.localToGlobal(const Offset(100, 0)) - box.localToGlobal(Offset.zero)).dx/100;

    // Odległość palców 80 → 120: skala 1,5.
    final Offset center = tester.getCenter(find.byKey(template(tester).contentCardsKey));
    final (a, b, _) = await stillAndMoving(tester, center - const Offset(40, 0), center + const Offset(40, 0), step: 8);
    expect(shownScale(), closeTo(1.5, 1e-6));
    expect(template(tester).pinchSize, initial);

    await a.up();
    await b.up();
    await tester.pump();
    expect(shownScale(), closeTo(1.5, 1e-6), reason: 'po puszczeniu bez skoku');
    await tester.pump(const Duration(milliseconds: 100));
    expect(shownScale(), inExclusiveRange(1, 1.5));
    await tester.pumpAndSettle();
    expect(shownScale(), closeTo(1, 1e-9));
    expect(box.localToGlobal(Offset.zero), origin);
    expect(fontSize(tester), initial);
    expect(changes, 0);
  });

  testWidgets('po szczypaniu wiersz pod palcami zostaje na swojej wysokości', (tester) async {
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
    final RenderBox box = contentBox(tester);
    final double left = box.localToGlobal(Offset.zero).dx;

    final Offset center = tester.getCenter(find.byType(SongWidgetTemplate));
    final Offset still = center - const Offset(40, 0);
    final (a, b, moving) = await stillAndMoving(tester, still, center + const Offset(40, 0));
    // Punkt treści (w starym układzie) pod punktem ogniskowym i pod ruchomym palcem.
    final Offset focal = (still + moving)/2;
    final Offset underFocal = box.globalToLocal(focal);
    final Offset underMoving = box.globalToLocal(moving);

    await a.up();
    await b.up();
    await tester.pump();
    final double layoutScale = fontSize(tester)/initial;
    expect(layoutScale, 1.25);
    expect(text.pixels, greaterThan(300));
    // Nowy układ ≈ stary w skali; pierwsza klatka rysuje to, co pod palcami.
    expectNear(box.localToGlobal(underMoving*layoutScale), moving);

    await tester.pumpAndSettle();
    expect(box.localToGlobal(underFocal*layoutScale).dy, closeTo(focal.dy, 1));
    expect(box.localToGlobal(Offset.zero).dx, left);
  });

  testWidgets('pasek rozmiaru wjeżdża z góry i się pojawia; wraca w górę i gaśnie', (tester) async {
    phoneView(tester);
    await pump(tester, _song('Wers'), onMinusTap: (_, _){}, onPlusTap: (_, _){});
    await tester.pumpAndSettle();
    double opacityOf(Finder finder) => tester.widget<FadeTransition>(find.ancestor(of: finder, matching: find.byType(FadeTransition)).first).opacity.value;
    final Finder bar = find.byIcon(MdiIcons.close);

    final (a, b) = await twoFingers(tester);
    await tester.pump(const Duration(milliseconds: 100));
    final double barTop = tester.getTopLeft(bar).dy;
    final double barOpacity = opacityOf(bar);
    expect(barOpacity, inExclusiveRange(0, 1));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(bar).dy, greaterThan(barTop), reason: 'wjeżdża z góry');
    expect(opacityOf(bar), 1);

    await a.up();
    await b.up();
    await tester.pump();
    await tester.tap(bar);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final double leavingTop = tester.getTopLeft(bar).dy;
    final double leavingOpacity = opacityOf(bar);
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.getTopLeft(bar).dy, lessThan(leavingTop), reason: 'wraca w górę');
    expect(opacityOf(bar), lessThan(leavingOpacity));
    await tester.pumpAndSettle();
    expect(bar, findsNothing);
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

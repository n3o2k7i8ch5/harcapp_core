import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:harcapp_core/song_book/displayed_song.dart';
import 'package:harcapp_core/song_book/providers.dart';
import 'package:harcapp_core/song_book/widgets/song_text_pinch.dart';
import 'package:harcapp_core/song_book/widgets/text_size_bar.dart';
import 'package:harcapp_core/values/dimen.dart';

import 'song_widget_test_utils.dart';

void main(){

  group('pasek rozmiaru i odliczanie', (){

    test('formatTextSize: „18”, „18,5”, bez śmieci zmiennoprzecinkowych', (){
      expect(formatTextSize(18), '18');
      expect(formatTextSize(18.5), '18,5');
      expect(formatTextSize(17.99999999), '18');
      expect(formatTextSize(14.500000000000002), '14,5');
    });

    testWidgets('widoczny przez całe szczypanie, znika 5 s po nim', (tester) async {
      phoneView(tester);
      await pump(tester, testSong('Wers'));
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
      await settleHidden(tester);
      expect(sizeBar(), findsNothing);
    });

    testWidgets('−/+ odracza znikanie o pełne 5 s', (tester) async {
      phoneView(tester);
      await pump(tester, testSong('Wers'));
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
      await settleHidden(tester);
      expect(sizeBar(), findsNothing);
    });

    testWidgets('kółko wokół ×: przy szczypaniu ukryte, po puszczeniu odlicza; nowe szczypanie i −/+ je doładowują', (tester) async {
      phoneView(tester);
      await pump(tester, testSong('Wers'));
      await tester.pumpAndSettle();

      var (a, b) = await twoFingers(tester);
      await tester.pump(const Duration(milliseconds: 400));
      expect((ring(tester), ringOpacity(tester)), (1, 0));
      await tester.pump(const Duration(seconds: 3));
      expect((ring(tester), ringOpacity(tester)), (1, 0), reason: 'w trakcie szczypania nie odlicza i go nie ma');

      await a.up();
      await b.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(ringOpacity(tester), inExclusiveRange(0, 1), reason: 'po puszczeniu się pojawia');
      await tester.pump(const Duration(milliseconds: 200));
      expect(ringOpacity(tester), 1);
      await tester.pump(const Duration(milliseconds: 2200));
      expect(ring(tester), closeTo(0.5, 0.05));

      // Kolejne szczypanie w trakcie odliczania: doładowanie do pełna, potem
      // gaśnie; po puszczeniu od nowa.
      (a, b) = await twoFingers(tester);
      await tester.pump(const Duration(milliseconds: 100));
      expect(ringOpacity(tester), 1);
      expect(ring(tester), allOf(greaterThan(0.5), lessThan(1)));
      await tester.pump(const Duration(milliseconds: 200));
      expect(ring(tester), 1);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(ringOpacity(tester), 0);
      await a.up();
      await b.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(ringOpacity(tester), 1);

      // −/+: szybkie doładowanie do pełna, potem odliczanie od nowa.
      await tester.pump(const Duration(milliseconds: 2500));
      final double before = ring(tester);
      await tester.tap(find.byIcon(MdiIcons.plus));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(ring(tester), allOf(greaterThan(before), lessThan(1)));
      await tester.pump(const Duration(milliseconds: 200));
      expect(ring(tester), closeTo(1, 0.01), reason: '−/+ zaczyna odliczanie od nowa');
      await tester.pump(const Duration(seconds: 1));
      expect(ring(tester), closeTo(0.8, 0.02));
      await tester.pump(const Duration(milliseconds: 4100));
      await settleHidden(tester);
      expect(sizeBar(), findsNothing);
    });

    testWidgets('szczypanie przy zamkniętym pasku (pierwsze, po samoczynnym schowaniu, po ×): kółko ani mignie', (tester) async {
      phoneView(tester);
      await pump(tester, testSong('Wers'));
      await tester.pumpAndSettle();

      /// Od otwarcia paska szczypaniem: przez cały czas wejścia kółko pełne i niewidoczne.
      Future<void> pinchWithoutRing() async {
        final (a, b) = await twoFingers(tester);
        for(int t = 0; t <= 400; t += 20){
          expect((ring(tester), ringOpacity(tester)), (1, 0), reason: '$t ms od otwarcia');
          await tester.pump(const Duration(milliseconds: 20));
        }
        await a.up();
        await b.up();
        await settleBar(tester);
      }

      await pinchWithoutRing();

      await tester.pump(const Duration(seconds: 5));
      await settleHidden(tester);
      expect(sizeBar(), findsNothing);
      await pinchWithoutRing();

      await tester.pump(const Duration(seconds: 2));
      await tester.tap(find.byIcon(MdiIcons.close));
      await settleHidden(tester);
      expect(sizeBar(), findsNothing);
      await pinchWithoutRing();
    });

    testWidgets('× zamyka pasek rozmiaru', (tester) async {
      phoneView(tester);
      await pump(tester, testSong('Wers'));
      await tester.pumpAndSettle();

      await pinch(tester, 1.2);
      expect(sizeBar(), findsOneWidget);

      await tester.tap(find.byIcon(MdiIcons.close));
      await settleHidden(tester);
      expect(sizeBar(), findsNothing);
    });

    testWidgets('pasek rozmiaru i przyciski: w obie strony wchodzą z góry, wychodzą w dół', (tester) async {
      phoneView(tester);
      await pump(tester, testSong('Wers'));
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

    testWidgets('na komputerze bez szczypania: „Aa” otwiera pasek z odliczającym kółkiem', (tester) async {
      phoneView(tester);
      int changes = 0;
      await pump(tester, testSong('Wers'), onTextSizeChanged: (_) => changes++);
      await tester.pumpAndSettle();
      final double initial = fontSize(tester);

      await pinch(tester, 1.5);
      expect((fontSize(tester), changes), (initial, 0));
      expect(sizeBar(), findsNothing);

      await tester.tap(find.byType(TextSizeIcon));
      await tester.pump();
      expect((ring(tester), ringOpacity(tester)), (1, 1));
      await tester.pump(const Duration(milliseconds: 2500));
      expect(ring(tester), closeTo(0.5, 0.05));
      await tester.pump(const Duration(milliseconds: 2500));
      await settleHidden(tester);
      expect(sizeBar(), findsNothing);
    }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  });

  group('przytrzymanie −/+', (){

    final TargetPlatformVariant mobile = TargetPlatformVariant.only(TargetPlatform.android);
    final TargetPlatformVariant desktopAndMobile = TargetPlatformVariant(<TargetPlatform>{TargetPlatform.macOS, TargetPlatform.android});

    /// Otwiera pasek: „Aa” na komputerze, szczypaniem tekstu na telefonie.
    Future<void> openBar(WidgetTester tester) async {
      if(SongTextPinch.supported){
        await pinch(tester, 1);
      }else{
        await tester.tap(find.byType(TextSizeIcon));
        await settleBar(tester);
      }
    }

    /// Otwarty pasek ([openBar]); zwraca kroki `−` (czy zmieniły rozmiar),
    /// kroki `+` trafiają do [plusSteps]; [onBoth] — `−` i `+` wciśnięte
    /// naraz. Bez [minusEnabled] `−` nieaktywny.
    Future<List<bool>> open(WidgetTester tester, {
      List<bool>? plusSteps,
      VoidCallback? onBoth,
      void Function(BuildContext context)? onTextSizeChanged,
      bool minusEnabled = true,
    }) async {
      phoneView(tester);
      final List<bool> steps = <bool>[];
      await pump(
        tester,
        testSong('Wers'),
        minusEnabled: minusEnabled,
        onMinusTap: (BuildContext _, bool changed) => steps.add(changed),
        onPlusTap: (BuildContext _, bool changed) => plusSteps?.add(changed),
        onMinusAndPlusTap: (BuildContext _) => onBoth?.call(),
        onTextSizeChanged: onTextSizeChanged,
      );
      await tester.pumpAndSettle();
      await openBar(tester);
      return steps;
    }

    /// Czy pasek dostaje informację o trwającym szczypaniu.
    bool pinching(WidgetTester tester) => tester.widget<TextSizeBarSwitcher>(find.byType(TextSizeBarSwitcher)).pinching;

    /// Palec na `−` albo [icon].
    Future<TestGesture> press(WidgetTester tester, {IconData? icon, int? pointer}) =>
        tester.startGesture(tester.getCenter(find.byIcon(icon ?? MdiIcons.minus)), pointer: pointer);

    /// Przytrzymanie `−` do granicy rozmiaru i puszczenie.
    Future<void> holdToLimit(WidgetTester tester) async {
      final TestGesture finger = await press(tester);
      await tester.pump(kLongPressTimeout);
      await tester.pump(const Duration(seconds: 4));
      expect(fontSize(tester), Dimen.textSizeLimit);
      await finger.up();
    }

    testWidgets('stuknięcie: jeden krok', (WidgetTester tester) async {
      final List<bool> steps = await open(tester);
      final double initial = fontSize(tester);

      await tester.tap(find.byIcon(MdiIcons.minus));
      await tester.pump(const Duration(seconds: 1));
      expect(steps, <bool>[true]);
      expect(fontSize(tester), initial - TextSizeProvider.fontSizeStep);
    }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

    testWidgets('przytrzymanie: krok po rozpoznaniu, potem co 100 ms; puszczenie zatrzymuje', (WidgetTester tester) async {
      final List<bool> steps = await open(tester);
      final double initial = fontSize(tester);

      final TestGesture finger = await press(tester);
      await tester.pump(kLongPressTimeout - const Duration(milliseconds: 1));
      expect(steps, isEmpty);
      await tester.pump(const Duration(milliseconds: 1));
      expect(steps.length, 1);
      await tester.pump(const Duration(milliseconds: 500));
      expect(steps.length, 6);

      await finger.up();
      await tester.pump(const Duration(seconds: 1));
      expect(steps, List<bool>.filled(6, true));
      expect(fontSize(tester), initial - 6*TextSizeProvider.fontSizeStep);
    }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

    testWidgets('przytrzymanie odracza znikanie paska; po puszczeniu pełne 5 s', (WidgetTester tester) async {
      final List<bool> steps = await open(tester);

      await tester.pump(const Duration(seconds: 4));
      final TestGesture finger = await press(tester);
      await tester.pump(kLongPressTimeout);
      // Kółko doładowuje się mimo kroków co 100 ms i zostaje pełne.
      for(int i = 0; i < 15; i++){
        await tester.pump(const Duration(milliseconds: 100));
        if(i >= 2) expect(ring(tester), greaterThan(0.95), reason: 'krok ${i + 2}: kółko pełne');
      }
      expect(steps.length, 16);
      expect(sizeBar(), findsOneWidget);

      await finger.up();
      await tester.pump(const Duration(milliseconds: 4500));
      expect(sizeBar(), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      await settleHidden(tester);
      expect(sizeBar(), findsNothing);
    }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

    testWidgets('przytrzymanie staje na granicy rozmiaru', (WidgetTester tester) async {
      final List<bool> steps = await open(tester);

      final TestGesture finger = await press(tester);
      await tester.pump(kLongPressTimeout);
      await tester.pump(const Duration(seconds: 4));
      final int count = steps.length;
      expect(steps.last, isFalse);
      expect(steps.where((bool changed) => !changed).length, 1, reason: 'jeden krok bez zmiany i koniec');
      expect(fontSize(tester), Dimen.textSizeLimit);
      await tester.pump(const Duration(seconds: 1));
      expect(steps.length, count);
      await finger.up();
    }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

    testWidgets('przytrzymanie + staje na górnej granicy', (WidgetTester tester) async {
      final List<bool> plus = <bool>[];
      await open(tester, plusSteps: plus);
      final double initial = fontSize(tester);

      final TestGesture finger = await press(tester, icon: MdiIcons.plus);
      await tester.pump(kLongPressTimeout);
      await tester.pump(const Duration(seconds: 6));
      final (int count, double top) = (plus.length, fontSize(tester));
      expect(top, greaterThan(initial));
      expect(plus.last, isFalse);
      expect(plus.where((bool changed) => !changed).length, 1, reason: 'jeden krok bez zmiany i koniec');
      await tester.pump(const Duration(seconds: 1));
      expect((plus.length, fontSize(tester)), (count, top));
      await finger.up();
    }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

    testWidgets('przytrzymanie od granicy: jeden krok bez zmiany; pasek otwarty, póki palec trzyma', (WidgetTester tester) async {
      final List<bool> steps = await open(tester);
      await holdToLimit(tester);
      final int count = steps.length;

      final TestGesture finger = await press(tester);
      await tester.pump(kLongPressTimeout);
      await tester.pump(const Duration(seconds: 10));
      expect(steps.length, count + 1);
      expect(steps.last, isFalse);
      expect(sizeBar(), findsOneWidget, reason: 'palec trzyma — pasek nie znika');
      expect(ring(tester), 1);

      await finger.up();
      await tester.pump(const Duration(milliseconds: 4500));
      expect(sizeBar(), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      await settleHidden(tester);
      expect(sizeBar(), findsNothing);
    }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

    testWidgets('palec tuż przed schowaniem paska: pasek zostaje, przytrzymanie działa', (WidgetTester tester) async {
      final List<bool> steps = await open(tester);

      // 4,6 s z 5 s odliczania; przytrzymanie rozpoznane dopiero po 5,1 s.
      await tester.pump(const Duration(milliseconds: 4200));
      final TestGesture finger = await press(tester);
      await tester.pump(kLongPressTimeout - const Duration(milliseconds: 1));
      expect(steps, isEmpty);
      expect(sizeBar(), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pump(const Duration(milliseconds: 500));
      expect(steps.length, 6);
      expect(sizeBar(), findsOneWidget);

      await finger.up();
      await tester.pump(const Duration(milliseconds: 4500));
      expect(sizeBar(), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      await settleHidden(tester);
      expect(sizeBar(), findsNothing);
      expect(steps.length, 6, reason: 'bez kroków przy chowaniu się paska');
    }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

    testWidgets('× w trakcie przytrzymania: bez kroków przy chowającym się pasku', (WidgetTester tester) async {
      final List<bool> steps = await open(tester);

      final TestGesture finger = await press(tester, pointer: 1);
      await tester.pump(kLongPressTimeout);
      await tester.pump(const Duration(milliseconds: 200));
      final double size = fontSize(tester);
      final int count = steps.length;
      await tester.tap(find.byIcon(MdiIcons.close), pointer: 2);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(sizeBar(), findsNothing);
      expect((steps.length, fontSize(tester)), (count, size));
      await finger.up();
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
    }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

    testWidgets('przerwanie palca (cancel) zatrzymuje kroki, odliczanie rusza', (WidgetTester tester) async {
      final List<bool> steps = await open(tester);

      final TestGesture finger = await press(tester);
      await tester.pump(kLongPressTimeout);
      await tester.pump(const Duration(milliseconds: 200));
      final int count = steps.length;
      await finger.cancel();
      await tester.pump(const Duration(seconds: 1));
      expect(steps.length, count);
      await tester.pump(const Duration(seconds: 4));
      await settleHidden(tester);
      expect(sizeBar(), findsNothing);
    }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

    testWidgets('drugi palec na tym samym przycisku nie przerywa przytrzymania', (WidgetTester tester) async {
      int both = 0;
      final List<bool> steps = await open(tester, onBoth: () => both++);

      final TestGesture first = await press(tester, pointer: 1);
      await tester.pump(kLongPressTimeout);
      await tester.pump(const Duration(milliseconds: 200));
      final TestGesture second = await press(tester, pointer: 2);
      await tester.pump(const Duration(milliseconds: 50));
      await second.up();
      final int count = steps.length;
      await tester.pump(const Duration(milliseconds: 500));
      expect(steps.length, greaterThanOrEqualTo(count + 4));

      await first.up();
      final int released = steps.length;
      await tester.pump(const Duration(seconds: 1));
      expect(steps.length, released);
      expect(both, 0, reason: 'dwa palce na jednym przycisku to nie − i + naraz');
    }, variant: desktopAndMobile);

    testWidgets('wyłączenie przycisku w trakcie przytrzymania kończy kroki na dobre', (WidgetTester tester) async {
      final List<bool> steps = <bool>[];
      final DisplayedSong song = testSong('Wers');
      void recordMinus(BuildContext _, bool changed) => steps.add(changed);
      void ignorePlus(BuildContext _, bool __){}
      phoneView(tester);
      await pump(tester, song, onMinusTap: recordMinus, onPlusTap: ignorePlus);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(TextSizeIcon));
      await settleBar(tester);

      final TestGesture finger = await press(tester);
      await tester.pump(kLongPressTimeout);
      await tester.pump(const Duration(milliseconds: 200));
      final (int count, double size) = (steps.length, fontSize(tester));
      await pump(tester, song, resizable: false, onPlusTap: ignorePlus);
      await tester.pump(const Duration(milliseconds: 500));
      expect((steps.length, fontSize(tester)), (count, size));

      // Ponowne włączenie nie wznawia powtarzania.
      await pump(tester, song, onMinusTap: recordMinus, onPlusTap: ignorePlus);
      await tester.pump(const Duration(milliseconds: 500));
      expect((steps.length, fontSize(tester)), (count, size));
      await finger.up();
    }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

    testWidgets('przytrzymanie z czytnika ekranu (bez palca): jeden krok', (WidgetTester tester) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      final List<bool> steps = await open(tester);

      final SemanticsNode minus = tester.getSemantics(find.byIcon(MdiIcons.minus));
      expect(minus.getSemanticsData().hasAction(SemanticsAction.longPress), isTrue);
      minus.owner!.performAction(minus.id, SemanticsAction.longPress);
      await tester.pump(const Duration(seconds: 2));
      expect(steps, <bool>[true]);
      semantics.dispose();
    }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

    testWidgets('telefon: pasek ze szczypania, przytrzymanie powtarza; przeciągnięcie z − nic nie zmienia', (WidgetTester tester) async {
      phoneView(tester);
      final List<bool> steps = <bool>[];
      await pump(tester, testSong('Wers'), onMinusTap: (BuildContext _, bool changed) => steps.add(changed));
      await tester.pumpAndSettle();
      await pinch(tester, 1);
      expect(sizeBar(), findsOneWidget);

      await tester.dragFrom(tester.getCenter(find.byIcon(MdiIcons.minus)), const Offset(0, -200));
      await tester.pump(const Duration(seconds: 1));
      expect(steps, isEmpty);

      final TestGesture finger = await press(tester);
      await tester.pump(kLongPressTimeout);
      await tester.pump(const Duration(milliseconds: 500));
      expect(steps, List<bool>.filled(6, true));
      await finger.up();
      await tester.pump(const Duration(seconds: 1));
      expect(steps.length, 6);
    }, variant: mobile);

    testWidgets('bęben przy przytrzymaniu jedzie równo, bez zatrzymań między krokami', (WidgetTester tester) async {
      await open(tester);

      /// Wartość na środku bębna, z położenia dowolnej widocznej liczby.
      double shown(){
        final Finder drum = find.byWidgetPredicate((Widget widget) => widget.runtimeType.toString() == '_SizeDrum');
        final Finder number = find.descendant(of: drum, matching: find.byType(Text)).first;
        final double value = double.parse(tester.widget<Text>(number).data!.replaceAll(',', '.'));
        final Transform transform = tester.widget<Transform>(find.ancestor(of: number, matching: find.byType(Transform)).first);
        return value - transform.transform.getTranslation().y/(1.1*Dimen.textSizeBig)*TextSizeProvider.fontSizeStep;
      }

      final TestGesture finger = await press(tester);
      await tester.pump(kLongPressTimeout);
      // Rozbieg bębna (300 ms = 3 kroki powtarzania po 100 ms).
      for(int i = 0; i < 3; i++) await tester.pump(const Duration(milliseconds: 100));
      final List<double> moves = <double>[];
      double last = shown();
      for(int t = 0; t < 600; t += 20){
        await tester.pump(const Duration(milliseconds: 20));
        final double now = shown();
        moves.add(last - now);
        last = now;
      }
      await finger.up();

      // Krok co 100 ms, więc na klatkę 20 ms przypada średnio 1/5 kroku.
      const double perFrame = TextSizeProvider.fontSizeStep/5;
      for(final double move in moves) expect(move, closeTo(perFrame, perFrame/10));
    }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

    testWidgets('usunięcie z drzewa w trakcie przytrzymania — koniec kroków, bez błędów', (WidgetTester tester) async {
      final List<bool> steps = await open(tester);

      final TestGesture finger = await press(tester);
      await tester.pump(kLongPressTimeout);
      // Po doładowaniu kółka — puszczenie niżej chciałoby ruszyć odliczanie.
      await tester.pump(const Duration(milliseconds: 300));
      final int count = steps.length;
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
      expect(steps.length, count);
      await finger.up();
      await tester.pump();
      expect(tester.takeException(), isNull);
    }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

    testWidgets('− i + naraz: raz onMinusAndPlusTap, bez kroków', (WidgetTester tester) async {
      final List<bool> plusSteps = <bool>[];
      int both = 0;
      final List<bool> steps = await open(tester, plusSteps: plusSteps, onBoth: () => both++);

      final TestGesture minus = await press(tester, pointer: 1);
      await tester.pump(kLongPressTimeout);
      await tester.pump(const Duration(milliseconds: 200));
      final int count = steps.length;
      final double size = fontSize(tester);
      expect(count, greaterThan(0));
      expect(both, 0);

      final TestGesture plus = await press(tester, icon: MdiIcons.plus, pointer: 2);
      expect(both, 1);
      await tester.pump(kLongPressTimeout);
      await tester.pump(const Duration(seconds: 1));
      expect(both, 1, reason: 'raz na zdarzenie');
      expect(steps.length, count);
      expect(plusSteps, isEmpty);
      expect(fontSize(tester), size);

      await plus.up();
      await minus.up();
      await tester.pump(const Duration(seconds: 1));
      expect((both, steps.length, plusSteps.length), (1, count, 0));
    }, variant: desktopAndMobile);

    testWidgets('− i + stuknięte naraz: puszczenie żadnego nie daje kroku', (WidgetTester tester) async {
      final List<bool> plusSteps = <bool>[];
      int both = 0;
      final List<bool> steps = await open(tester, plusSteps: plusSteps, onBoth: () => both++);
      final double size = fontSize(tester);

      final TestGesture minus = await press(tester, pointer: 1);
      await tester.pump(const Duration(milliseconds: 50));
      final TestGesture plus = await press(tester, icon: MdiIcons.plus, pointer: 2);
      await tester.pump(const Duration(milliseconds: 50));
      await plus.up();
      await tester.pump(const Duration(milliseconds: 50));
      await minus.up();
      await tester.pump(const Duration(seconds: 1));
      expect((both, steps.length, plusSteps.length), (1, 0, 0));
      expect(fontSize(tester), size);
    }, variant: desktopAndMobile);

    testWidgets('po puszczeniu jednego z − i + drugi nie wraca do powtarzania', (WidgetTester tester) async {
      final List<bool> plusSteps = <bool>[];
      int both = 0;
      final List<bool> steps = await open(tester, plusSteps: plusSteps, onBoth: () => both++);

      final TestGesture minus = await press(tester, pointer: 1);
      await tester.pump(kLongPressTimeout);
      await tester.pump(const Duration(milliseconds: 200));
      final TestGesture plus = await press(tester, icon: MdiIcons.plus, pointer: 2);
      await tester.pump(const Duration(milliseconds: 100));
      final int count = steps.length;

      await plus.up();
      await tester.pump(kLongPressTimeout);
      await tester.pump(const Duration(seconds: 1));
      expect(steps.length, count, reason: 'trzymany − stoi');

      // Ponowne + przy wciąż trzymanym − to nadal to samo zdarzenie.
      final TestGesture plusAgain = await press(tester, icon: MdiIcons.plus, pointer: 3);
      await tester.pump(const Duration(milliseconds: 50));
      await plusAgain.up();
      await tester.pump(const Duration(milliseconds: 500));
      expect((both, steps.length, plusSteps.length), (1, count, 0));

      await minus.up();
      await tester.pump(const Duration(seconds: 1));
      expect(steps.length, count);

      // Świeże wciśnięcie znów działa.
      await tester.tap(find.byIcon(MdiIcons.minus));
      await tester.pump(const Duration(milliseconds: 500));
      expect(steps.length, count + 1);
    }, variant: desktopAndMobile);

    testWidgets('− i + naraz po puszczeniu obu: onMinusAndPlusTap znów', (WidgetTester tester) async {
      int both = 0;
      await open(tester, onBoth: () => both++);

      for(int i = 1; i <= 2; i++){
        final TestGesture plus = await press(tester, icon: MdiIcons.plus, pointer: 2*i);
        await tester.pump(const Duration(milliseconds: 50));
        final TestGesture minus = await press(tester, pointer: 2*i + 1);
        await tester.pump(const Duration(milliseconds: 50));
        await minus.up();
        await plus.up();
        await tester.pump(const Duration(milliseconds: 500));
        expect(both, i);
      }
    }, variant: desktopAndMobile);

    testWidgets('telefon: dwa palce na − i + (z lekkim ruchem) nie szczypią i nie zmieniają rozmiaru; raz onMinusAndPlusTap', (WidgetTester tester) async {
      final List<bool> plusSteps = <bool>[];
      int both = 0;
      int changes = 0;
      final List<bool> steps = await open(tester, plusSteps: plusSteps, onBoth: () => both++, onTextSizeChanged: (BuildContext _) => changes++);
      final double size = fontSize(tester);

      final TestGesture minus = await press(tester, pointer: 1);
      final TestGesture plus = await press(tester, icon: MdiIcons.plus, pointer: 2);
      await tester.pump();
      for(int i = 1; i <= 5; i++){
        await minus.moveBy(const Offset(-2, 1));
        await plus.moveBy(const Offset(3, -1));
        await tester.pump(const Duration(milliseconds: 100));
        expect(pinching(tester), isFalse, reason: 'ruch $i: bez szczypania');
        expect(fontSize(tester), size);
      }
      await tester.pump(kLongPressTimeout);
      expect(ringOpacity(tester), 1, reason: 'kółko widać — to nie szczypanie');
      await minus.up();
      await plus.up();
      await tester.pump(const Duration(seconds: 1));
      expect((both, steps.length, plusSteps.length, changes, fontSize(tester)), (1, 0, 0, 0, size));
    }, variant: mobile);

    testWidgets('po − i + naraz i puszczeniu obu czytnik ekranu znów daje kroki', (WidgetTester tester) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      final List<bool> plusSteps = <bool>[];
      int both = 0;
      final List<bool> steps = await open(tester, plusSteps: plusSteps, onBoth: () => both++);

      final TestGesture minus = await press(tester, pointer: 1);
      final TestGesture plus = await press(tester, icon: MdiIcons.plus, pointer: 2);
      await tester.pump(const Duration(milliseconds: 50));
      await plus.up();
      await minus.up();
      await tester.pump(const Duration(milliseconds: 50));
      expect((both, steps.length, plusSteps.length), (1, 0, 0), reason: 'stuknięcia z puszczenia zablokowane');

      for(final IconData icon in <IconData>[MdiIcons.minus, MdiIcons.plus]){
        final SemanticsNode node = tester.getSemantics(find.byIcon(icon));
        node.owner!.performAction(node.id, SemanticsAction.tap);
        await tester.pump(const Duration(milliseconds: 300));
      }
      expect((both, steps.length, plusSteps.length), (1, 1, 1));
      semantics.dispose();
    }, variant: desktopAndMobile);

    testWidgets('wyłączony − nie trzyma paska i nie daje − i + naraz', (WidgetTester tester) async {
      final List<bool> plusSteps = <bool>[];
      int both = 0;
      await open(tester, plusSteps: plusSteps, onBoth: () => both++, minusEnabled: false);

      final TestGesture minus = await press(tester, pointer: 1);
      await tester.pump(kLongPressTimeout);
      await tester.tap(find.byIcon(MdiIcons.plus), pointer: 2);
      await tester.pump(const Duration(milliseconds: 300));
      expect(both, 0);
      expect(plusSteps, <bool>[true]);

      await tester.pump(const Duration(milliseconds: 5200));
      await settleHidden(tester);
      expect(sizeBar(), findsNothing, reason: 'palec na wyłączonym − nie wstrzymuje odliczania');
      await minus.up();
    }, variant: desktopAndMobile);

    testWidgets('wyłączenie i od razu włączenie (między krokami) kończy powtarzanie; wyłączenie puszcza trzymanie', (WidgetTester tester) async {
      final List<bool> steps = <bool>[];
      final DisplayedSong song = testSong('Wers');
      void recordMinus(BuildContext _, bool changed) => steps.add(changed);
      phoneView(tester);
      await pump(tester, song, onMinusTap: recordMinus);
      await tester.pumpAndSettle();
      await openBar(tester);

      final TestGesture finger = await press(tester);
      await tester.pump(kLongPressTimeout);
      await tester.pump(const Duration(milliseconds: 250));
      final int count = steps.length;
      await pump(tester, song, minusEnabled: false);
      await pump(tester, song, onMinusTap: recordMinus);
      await tester.pump(const Duration(milliseconds: 500));
      expect(steps.length, count);

      // Palec dalej na −, ale trzymanie puszczone — pasek się chowa.
      await tester.pump(const Duration(milliseconds: 5000));
      await settleHidden(tester);
      expect(sizeBar(), findsNothing);
      await finger.up();
    }, variant: desktopAndMobile);

    testWidgets('palec z zamkniętego paska nie rusza nowego: puszczony przy trzymanym − na nowym pasku', (WidgetTester tester) async {
      final List<bool> steps = await open(tester);
      // Na granicy rozmiaru przytrzymanie nie powtarza kroków (nie odnawia
      // odliczania) — pasek trzyma tylko palec.
      await holdToLimit(tester);
      await tester.pump(const Duration(milliseconds: 500));

      final TestGesture old = await press(tester, pointer: 1);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.byIcon(MdiIcons.close), pointer: 2);
      await tester.pump(const Duration(milliseconds: 100));
      // Wychodzący pasek nie przyjmuje palców.
      expect(find.byIcon(MdiIcons.minus).hitTestable(), findsNothing);
      await tester.pump(const Duration(milliseconds: 50));

      // Nowy pasek, zanim stary zniknie.
      if(SongTextPinch.supported){
        final (TestGesture a, TestGesture b) = await twoFingers(tester, pointer: 7);
        await a.up();
        await b.up();
      }else{
        // „Aa” w trakcie przejścia jest jeszcze za krawędzią paska.
        tester.state<TextSizeBarSwitcherState>(find.byType(TextSizeBarSwitcher)).open();
      }
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byIcon(MdiIcons.minus), findsNWidgets(2), reason: 'stary pasek jeszcze wychodzi');
      final TestGesture fresh = await tester.startGesture(tester.getCenter(find.byIcon(MdiIcons.minus).hitTestable()), pointer: 6);
      await tester.pump(const Duration(milliseconds: 20));
      expect(find.byIcon(MdiIcons.minus), findsNWidgets(2), reason: 'stary palec puszcza na wciąż obecnym starym pasku');
      await old.up();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byIcon(MdiIcons.minus), findsOneWidget);

      for(int i = 0; i < 7; i++) await tester.pump(const Duration(seconds: 1));
      expect(sizeBar(), findsOneWidget, reason: 'nowy palec trzyma — puszczenie starego nic nie zmienia');
      expect(steps.last, isFalse, reason: 'nowy palec trzyma − na granicy');

      await fresh.up();
      await tester.pump(const Duration(milliseconds: 4500));
      expect(sizeBar(), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      await settleHidden(tester);
      expect(sizeBar(), findsNothing);
    }, variant: desktopAndMobile);

    testWidgets('telefon: dotknięcie zamykanego paska nic nie robi; po otwarciu szczypaniem − działa, pasek się chowa', (WidgetTester tester) async {
      final List<bool> plusSteps = <bool>[];
      int both = 0;
      final List<bool> steps = await open(tester, plusSteps: plusSteps, onBoth: () => both++);

      await tester.tap(find.byIcon(MdiIcons.close));
      await tester.pump(const Duration(milliseconds: 100));
      final TestGesture minus = await tester.startGesture(tester.getCenter(find.byIcon(MdiIcons.minus)), pointer: 5);
      final TestGesture plus = await tester.startGesture(tester.getCenter(find.byIcon(MdiIcons.plus)), pointer: 6);
      await tester.pump(const Duration(milliseconds: 400));
      expect(sizeBar(), findsNothing);
      await minus.up();
      await plus.up();
      await tester.pump();

      await pinch(tester, 1);
      await tester.tap(find.byIcon(MdiIcons.minus));
      await tester.pump(const Duration(milliseconds: 300));
      expect(both, 0);
      expect(steps, <bool>[true]);
      expect(plusSteps, isEmpty);
      await tester.pump(const Duration(seconds: 5));
      await settleHidden(tester);
      expect(sizeBar(), findsNothing);
    }, variant: mobile);

    testWidgets('telefon: szczypanie w trakcie powtarzania − zatrzymuje kroki', (WidgetTester tester) async {
      final List<bool> steps = await open(tester);

      final TestGesture finger = await press(tester, pointer: 1);
      await tester.pump(kLongPressTimeout);
      await tester.pump(const Duration(milliseconds: 250));
      expect(steps.length, greaterThan(1));
      final (TestGesture a, TestGesture b) = await twoFingers(tester, pointer: 7);
      expect(pinching(tester), isTrue);
      final int count = steps.length;
      await tester.pump(const Duration(milliseconds: 500));
      expect(steps.length, count, reason: 'w trakcie szczypania − nie zmienia rozmiaru');
      await a.up();
      await b.up();
      await tester.pump(const Duration(milliseconds: 500));
      expect(steps.length, count, reason: 'powtarzanie skończone na dobre');
      await finger.up();
    }, variant: mobile);

    testWidgets('telefon: szczypanie przy trzymanym −: po jego końcu pasek dalej czeka na puszczenie', (WidgetTester tester) async {
      await open(tester);

      final TestGesture finger = await press(tester, pointer: 1);
      await tester.pump(const Duration(milliseconds: 300));
      final (TestGesture a, TestGesture b) = await twoFingers(tester, pointer: 7);
      await tester.pump(const Duration(milliseconds: 300));
      await a.up();
      await b.up();
      await tester.pump();
      await tester.pump(const Duration(seconds: 6));
      expect(sizeBar(), findsOneWidget, reason: 'palec trzyma — bez odliczania');
      expect(ring(tester), 1);

      await finger.up();
      await tester.pump(const Duration(milliseconds: 4500));
      expect(sizeBar(), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      await settleHidden(tester);
      expect(sizeBar(), findsNothing);
    }, variant: mobile);

    testWidgets('telefon: szczypanie kończy się w trakcie doładowania przy trzymanym −, puszczonym przed końcem doładowania — pasek się chowa', (WidgetTester tester) async {
      await open(tester);
      await tester.pump(const Duration(milliseconds: 2500));
      expect(ring(tester), lessThan(0.6));

      final TestGesture finger = await press(tester, pointer: 1);
      await tester.pump(const Duration(milliseconds: 30));
      final (TestGesture a, TestGesture b) = await twoFingers(tester, pointer: 7);
      await tester.pump(const Duration(milliseconds: 30));
      await a.up();
      await b.up();
      await tester.pump(const Duration(milliseconds: 30));
      expect(ring(tester), lessThan(1), reason: 'doładowanie trwa');
      await finger.up();
      await tester.pump(const Duration(milliseconds: 30));
      expect(ring(tester), lessThan(1), reason: 'doładowanie trwa');

      await tester.pump(const Duration(seconds: 6));
      await settleHidden(tester);
      expect(sizeBar(), findsNothing);
    }, variant: mobile);

    testWidgets('szybkie stuknięcia nie zaczynają doładowania od nowa', (WidgetTester tester) async {
      await open(tester);
      await tester.pump(const Duration(milliseconds: 2500));

      // Doładowanie 250 ms; stuknięcia co 60 ms go nie wstrzymują.
      // Doładowanie (250 ms od pierwszej klatki po pierwszym stuknięciu)
      // kończy się jak bez kolejnych stuknięć; od nowa po każdym — dopiero
      // 250 ms po ostatnim.
      for(int i = 0; i < 4; i++){
        await tester.tap(find.byIcon(MdiIcons.plus));
        await tester.pump(const Duration(milliseconds: 60));
      }
      await tester.pump(const Duration(milliseconds: 80));
      expect(ring(tester), closeTo(1, 0.005));
    }, variant: desktopAndMobile);

  });

  group('cykl życia', (){

    testWidgets('usunięcie z drzewa po szczypaniu, przed zniknięciem paska — bez błędów', (tester) async {
      phoneView(tester);
      await pump(tester, testSong('Wers'));
      await tester.pumpAndSettle();

      await pinch(tester, 1.2);
      await tester.pump(const Duration(seconds: 1));
      expect(sizeBar(), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
      expect(tester.takeException(), isNull);
    });

    testWidgets('usunięcie z drzewa w trakcie doładowania kółka — bez błędów', (tester) async {
      phoneView(tester);
      await pump(tester, testSong('Wers'));
      await tester.pumpAndSettle();

      await pinch(tester, 1);
      await tester.pump(const Duration(seconds: 2));
      await tester.tap(find.byIcon(MdiIcons.plus));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
    });

  });
}

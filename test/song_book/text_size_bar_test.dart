import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:harcapp_core/song_book/providers.dart';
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
      await tester.pumpAndSettle();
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
      await tester.pumpAndSettle();
      expect(sizeBar(), findsNothing);
    });

    testWidgets('kółko wokół ×: przy szczypaniu ukryte, po puszczeniu odlicza; nowe szczypanie i −/+ je doładowują', (tester) async {
      phoneView(tester);
      await pump(tester, testSong('Wers'));
      await tester.pumpAndSettle();

      var (a, b) = await twoFingers(tester);
      await frames(tester, 400);
      expect((ring(tester), ringOpacity(tester)), (1, 0));
      await tester.pump(const Duration(seconds: 3));
      expect((ring(tester), ringOpacity(tester)), (1, 0), reason: 'w trakcie szczypania nie odlicza i go nie ma');

      await a.up();
      await b.up();
      await frames(tester, 100);
      expect(ringOpacity(tester), inExclusiveRange(0, 1), reason: 'po puszczeniu się pojawia');
      await frames(tester, 200);
      expect(ringOpacity(tester), 1);
      await tester.pump(const Duration(milliseconds: 2200));
      expect(ring(tester), closeTo(0.5, 0.05));

      // Kolejne szczypanie w trakcie odliczania: doładowanie do pełna, potem
      // gaśnie; po puszczeniu od nowa.
      (a, b) = await twoFingers(tester);
      await frames(tester, 100);
      expect(ringOpacity(tester), 1);
      expect(ring(tester), allOf(greaterThan(0.5), lessThan(1)));
      await frames(tester, 200);
      expect(ring(tester), 1);
      await frames(tester, 300);
      expect(ringOpacity(tester), 0);
      await a.up();
      await b.up();
      await frames(tester, 300);
      expect(ringOpacity(tester), 1);

      // −/+: szybkie doładowanie do pełna, potem odliczanie od nowa.
      await tester.pump(const Duration(milliseconds: 2500));
      final double before = ring(tester);
      await tester.tap(find.byIcon(MdiIcons.plus));
      await frames(tester, 100);
      expect(ring(tester), allOf(greaterThan(before), lessThan(1)));
      await frames(tester, 200);
      expect(ring(tester), closeTo(1, 0.01), reason: '−/+ zaczyna odliczanie od nowa');
      await tester.pump(const Duration(seconds: 1));
      expect(ring(tester), closeTo(0.8, 0.02));
      await tester.pumpAndSettle();
      expect(sizeBar(), findsNothing);
    });

    testWidgets('szczypanie przy zamkniętym pasku (pierwsze, po samoczynnym schowaniu, po ×): kółko ani mignie', (tester) async {
      phoneView(tester);
      await pump(tester, testSong('Wers'));
      await tester.pumpAndSettle();

      /// Od otwarcia paska szczypaniem: w każdej klatce kółko pełne i niewidoczne.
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
      await tester.pumpAndSettle();
      expect(sizeBar(), findsNothing);
      await pinchWithoutRing();

      await tester.pump(const Duration(seconds: 2));
      await tester.tap(find.byIcon(MdiIcons.close));
      await tester.pumpAndSettle();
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
      await tester.pumpAndSettle();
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
      await tester.pumpAndSettle();
      expect(sizeBar(), findsNothing);
    }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  });

  group('przytrzymanie −/+', (){

    /// Pasek otwarty „Aa”; zwraca kroki `−` (czy zmieniły rozmiar).
    Future<List<bool>> open(WidgetTester tester) async {
      phoneView(tester);
      final List<bool> steps = <bool>[];
      await pump(tester, testSong('Wers'), onMinusTap: (BuildContext _, bool changed) => steps.add(changed));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(TextSizeIcon));
      await frames(tester, 400);
      return steps;
    }

    Future<TestGesture> press(WidgetTester tester) => tester.startGesture(tester.getCenter(find.byIcon(MdiIcons.minus)));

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
        await frames(tester, 100);
        if(i >= 2) expect(ring(tester), greaterThan(0.95), reason: 'krok ${i + 2}: kółko pełne');
      }
      expect(steps.length, 16);
      expect(sizeBar(), findsOneWidget);

      await finger.up();
      await tester.pump(const Duration(milliseconds: 4500));
      expect(sizeBar(), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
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
      await frames(tester, 300);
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
      await tester.pump(const Duration(milliseconds: 200));
      final int count = steps.length;
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
      expect(steps.length, count);
      expect(tester.takeException(), isNull);
      await finger.up();
    }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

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

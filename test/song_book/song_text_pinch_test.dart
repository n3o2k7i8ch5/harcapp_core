import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/rendering.dart';
import 'package:harcapp_core/song_book/providers.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:harcapp_core/song_book/widgets/key_bar.dart';
import 'package:harcapp_core/song_book/widgets/song_text_pinch.dart';
import 'package:harcapp_core/song_book/widgets/song_widget_template.dart';
import 'package:harcapp_core/song_book/widgets/text_size_bar.dart';
import 'package:harcapp_core/values/dimen.dart';

import 'song_widget_test_utils.dart';

void main(){

  final TargetPlatformVariant mobile = TargetPlatformVariant.only(TargetPlatform.android);

  group('szczypanie i rozmiar', (){

    test('pinchTextScale: z rozstawu w poziomie względem palca dalszego od lewego brzegu; prawie pionowo — z pionu', (){
      double scale((Offset, Offset) start, (Offset, Offset) now) =>
          pinchTextScale(start: start, now: now, textLeft: 10);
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

    testWidgets('nowa treść w trakcie szczypania: szczypanie przestaje działać', (tester) async {
      phoneView(tester);
      int changes = 0;
      await pump(tester, testSong('Wers'), onTextSizeChanged: (_) => changes++);
      await tester.pumpAndSettle();

      final (a, b) = await twoFingers(tester);
      await spread(tester, a, b, 1.2);
      await pump(tester, testSong('Wers drugi'), onTextSizeChanged: (_) => changes++);
      await tester.pump();
      final double size = fontSize(tester);

      await b.moveBy(const Offset(40, 0));
      await tester.pump();
      expect(fontSize(tester), size);
      await a.up();
      await b.up();
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(changes, 0);
    });

    testWidgets('rozsunięcie powiększa, zsunięcie zmniejsza, w granicach; pasek z rozmiarem', (tester) async {
      phoneView(tester);

      final List<bool> minus = [];
      final List<bool> plus = [];
      int changes = 0;
      await pump(tester, testSong('Wers'),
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
      expect(find.text(formatTextSize(bigger)), findsOneWidget);

      // Bez zmiany rozmiaru — bez sygnału.
      await pinch(tester, 1);
      expect(changes, 1);

      await pinch(tester, 0.6);
      expect(fontSize(tester), lessThan(bigger));
      expect(changes, 2);

      // Daleko poza granice — w granicach: ruchomy palec pod lewy brzeg
      // tekstu i daleko od niego.
      final double y = pinchCenter(tester).dy;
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
    }, variant: mobile);

    testWidgets('szczypanie poza tekstem i chwytami (nagłówek, pasek przycisków) nic nie robi', (WidgetTester tester) async {
      phoneView(tester);
      int changes = 0;
      await pump(tester, testSong('Wers'), onTextSizeChanged: (BuildContext _) => changes++);
      await tester.pumpAndSettle();
      final double initial = fontSize(tester);

      /// Palce w [a] i [b] rozsuwane o 40 px każdy.
      Future<void> pinchAt(Offset a, Offset b) async {
        final TestGesture first = await tester.startGesture(a, pointer: 1);
        final TestGesture second = await tester.startGesture(b, pointer: 2);
        await tester.pump();
        for(int i = 1; i <= 2; i++){
          await first.moveBy(const Offset(-20, 0));
          await second.moveBy(const Offset(20, 0));
          await tester.pump();
        }
        await first.up();
        await second.up();
        await settleBar(tester);
      }

      final Offset title = tester.getCenter(find.text('Piosenka').first);
      final Offset buttons = tester.getCenter(find.byKey(const ValueKey('buttons')));
      final Offset text = pinchCenter(tester);
      expect(tester.getRect(find.byType(SongTextPinchArea)).contains(buttons), isFalse);

      await pinchAt(title - const Offset(60, 0), title + const Offset(60, 0));
      await pinchAt(buttons - const Offset(60, 0), buttons + const Offset(60, 0));
      // Jeden palec na tekście, drugi poza nim — też nie.
      await pinchAt(text, title);
      await pinchAt(buttons, text);
      expect((fontSize(tester), changes), (initial, 0));
      expect(sizeBar(), findsNothing);

      // Ten sam ruch na tekście — szczypie.
      await pinchAt(text - const Offset(60, 0), text + const Offset(60, 0));
      expect(fontSize(tester), greaterThan(initial));
      expect(changes, 1);
      expect(sizeBar(), findsOneWidget);
    }, variant: mobile);

    testWidgets('stojący palec i ruchomy w poziomie: rozmiar co klatkę, litera zostaje pod ruchomym palcem', (tester) async {
      phoneView(tester);
      chordsTrailing(true);
      int changes = 0;
      const String lyrics = 'Wers pierwszy';
      await pump(tester, testSong(lyrics), onTextSizeChanged: (_) => changes++);
      await tester.pumpAndSettle();
      final double initial = fontSize(tester);
      final double left = textLeft(tester, lyrics);
      final RenderParagraph paragraph = tester.renderObject<RenderParagraph>(find.text(lyrics));

      final Offset start = Offset(200, tester.getCenter(find.text(lyrics)).dy);
      final TextPosition letter = paragraph.getPositionForOffset(paragraph.globalToLocal(start));
      expect(letter.offset, inExclusiveRange(0, lyrics.length));

      final (a, b, moving) = await stillAndMoving(tester, start - const Offset(80, 0), start, steps: 8, step: const Offset(5, 0), check: (moving){
        expect(fontSize(tester), snap(initial*(moving.dx - left)/(start.dx - left)), reason: 'rozmiar w trakcie gestu');
      });
      expect(fontSize(tester), greaterThan(initial));

      // Ta sama litera pod ruchomym palcem (z dokładnością do kroku rozmiaru).
      final double letterLeft = paragraph.localToGlobal(paragraph.getOffsetForCaret(letter, Rect.zero)).dx;
      expect(moving.dx, inInclusiveRange(letterLeft - 5, letterLeft + fontSize(tester) + 5));
      expect(textLeft(tester, lyrics), left, reason: 'tekst się nie przesuwa');

      await a.up();
      await b.up();
      await settleHidden(tester);
      expect(changes, 1);
    });

    final ValueVariant<bool> trailing = ValueVariant({false, true});
    testWidgets('szerokie chwyty po lewej i po prawej: skala od lewego brzegu słów', (tester) async {
      phoneView(tester);
      chordsTrailing(trailing.currentValue!);
      await pump(tester, testSong('Wers', chords: 'a d e a d'));
      await tester.pumpAndSettle();
      final double initial = fontSize(tester);
      final double left = textLeft(tester, 'Wers');
      final double y = tester.getCenter(find.text('Wers')).dy;

      final (a, b, _) = await stillAndMoving(tester, Offset(left + 20, y), Offset(left + 100, y), steps: 6, step: const Offset(5, 0), check: (moving){
        expect(fontSize(tester), snap(initial*(moving.dx - left)/100));
      });
      expect(fontSize(tester), greaterThan(initial));
      await a.up();
      await b.up();
      await tester.pump();
    }, variant: trailing);

    testWidgets('trzeci palec i puszczenie jednego z pary: rozmiar bez skoku', (tester) async {
      phoneView(tester);
      int changes = 0;
      await pump(tester, testSong('Wers'), onTextSizeChanged: (_) => changes++);
      await tester.pumpAndSettle();
      final Offset center = pinchCenter(tester);

      final double initial = fontSize(tester);
      final (a, b) = await twoFingers(tester);
      await spread(tester, a, b, 1.2);
      final double pinched = fontSize(tester);
      expect(pinched, greaterThan(initial));

      // Trzeci palec dalej na tekście — para i rozmiar bez zmian.
      final TestGesture c = await tester.startGesture(center + const Offset(130, 0), pointer: 3);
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
      await settleHidden(tester);
      expect(fontSize(tester), last);
      expect(changes, 1);
    });

    testWidgets('trzeci palec po zsunięciu poniżej minimum: nowa para od minimum, znów powiększa', (tester) async {
      phoneView(tester);
      await pump(tester, testSong('Wers'));
      await tester.pumpAndSettle();
      final double left = textLeft(tester, 'Wers');
      final double y = tester.getCenter(find.text('Wers')).dy;

      // Ruchomy palec za stojący i dalej, aż skala spadnie do 0.
      final (a, b, _) = await stillAndMoving(tester, Offset(left + 50, y), Offset(left + 250, y), step: const Offset(-50, 0));
      expect(fontSize(tester), Dimen.textSizeLimit);

      final TestGesture c = await tester.startGesture(Offset(left + 200, y), pointer: 3);
      await b.up();
      await tester.pump();
      // Para (a, c): c z 200 na 260 od lewego brzegu — skala 1,3 od minimum.
      await c.moveBy(const Offset(60, 0));
      await tester.pump();
      expect(fontSize(tester), snap(Dimen.textSizeLimit*1.3));

      await a.up();
      await c.up();
      await tester.pump();
    });

    testWidgets('bez -/+ (rozmiar zablokowany) szczypanie nic nie robi', (tester) async {
      phoneView(tester);
      int changes = 0;
      await pump(tester, testSong('Wers'), resizable: false, onTextSizeChanged: (_) => changes++);
      await tester.pumpAndSettle();
      final double initial = fontSize(tester);

      await pinch(tester, 1.5);
      expect((fontSize(tester), changes), (initial, 0));
      expect(sizeBar(), findsNothing);
    });

    testWidgets('na telefonie bez przycisku „Aa” (szczypanie)', (tester) async {
      await pump(tester, testSong('Wers'));
      await tester.pumpAndSettle();
      expect(find.byType(TextSizeIcon), findsNothing);
    });

  });

  group('gesty i cykl życia', (){

    testWidgets('przerwane szczypanie (cancel) kończy gest jak puszczenie', (tester) async {
      phoneView(tester);
      int changes = 0;
      await pump(tester, testSong('Wers'), onTextSizeChanged: (_) => changes++);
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
      await settleHidden(tester);
      expect(sizeBar(), findsNothing);
    });

    testWidgets('usunięcie z drzewa w trakcie szczypania — bez błędów', (tester) async {
      phoneView(tester);
      int changes = 0;
      await pump(tester, testSong('Wers'), onTextSizeChanged: (_) => changes++);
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

    testWidgets('szczypanie na stronach (PageView) z długim tekstem: strona stoi, linia między palcami zostaje na miejscu', (tester) async {
      phoneView(tester);
      final PageController pages = PageController();
      addTearDown(pages.dispose);
      final String lyrics = List.generate(120, (i) => 'Wers $i').join('\n');
      await pump(tester, testSong(lyrics),
        around: (template) => PageView(controller: pages, children: [template, const SizedBox()]),
      );
      await tester.pumpAndSettle();
      // Palce na środku tekstu ([twoFingers]).
      final Offset center = pinchCenter(tester);
      final double initial = fontSize(tester);
      final ScrollPosition text = tester.state<ScrollableState>(find.descendant(
        of: find.byType(SongWidgetTemplate),
        matching: find.byType(Scrollable),
      ).first).position;

      // Miejsce w słowach na wysokości palców, w rozmiarach czcionki.
      double lineAt(double y) => (y - tester.getRect(find.text(lyrics)).top)/fontSize(tester);
      final double line = lineAt(center.dy);

      // Szczypanie z przesunięciem obu palców w lewo: strona stoi, tekst
      // przewija się tylko tyle, żeby linia między palcami została.
      final (a, b) = await twoFingers(tester, half: 40);
      await spread(tester, a, b, 3, half: 40, shift: const Offset(-60, 0));
      expect(fontSize(tester), greaterThan(initial));
      expect(pages.page, 0);
      expect(lineAt(center.dy), moreOrLessEquals(line, epsilon: .05));

      // Oba palce w górę bez zmiany rozstawu: ani rozmiar, ani tekst.
      final double size = fontSize(tester);
      final double pixels = text.pixels;
      for(int i = 1; i <= 3; i++){
        await a.moveBy(const Offset(0, -25));
        await b.moveBy(const Offset(0, -25));
        await tester.pump();
      }
      expect((fontSize(tester), text.pixels, pages.page), (size, pixels, 0));
      await a.up();
      await b.up();
      await settleBar(tester);
      expect((fontSize(tester), text.pixels, pages.page), (size, pixels, 0));

      // Jeden palec przewija tekst i przesuwa strony.
      await tester.dragFrom(center, const Offset(0, -150));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(text.pixels, greaterThan(0));
      await tester.dragFrom(center, const Offset(-300, 0));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(pages.page, 1);
    });

    testWidgets('drugi palec blokuje dotknięcie pod palcem, który stoi', (tester) async {
      phoneView(tester);

      // Dotknięcie chwytów otwiera pasek tonacji.
      await pump(tester, testSong('Wers', userStates: TestUserStates()));
      await tester.pumpAndSettle();
      final Offset chords = tester.getCenter(find.text('a'));

      // Jeden palec: dotknięcie działa.
      await tester.tapAt(chords);
      await settleKeyBar(tester);
      expect(find.byType(KeyBar), findsOneWidget);
      await tester.tap(find.descendant(of: find.byType(KeyBar), matching: find.byIcon(MdiIcons.close)));
      await tester.pumpAndSettle();
      expect(find.byType(KeyBar), findsNothing);

      // Dwa palce, rusza się tylko drugi: ani przytrzymania, ani dotknięcia.
      final TestGesture still = await tester.startGesture(chords, pointer: 11);
      final TestGesture moving = await tester.startGesture(chords + const Offset(100, 0), pointer: 12);
      await tester.pump();
      for(int i = 1; i <= 5; i++){
        await moving.moveBy(const Offset(0, 20));
        await tester.pump(const Duration(milliseconds: 200));
      }
      await moving.up();
      await still.up();
      await tester.pumpAndSettle();
      expect(find.byType(KeyBar), findsNothing);
    });

  });
}

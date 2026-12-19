import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:harcapp_core/comm_classes/app_text_style.dart';
import 'package:harcapp_core/song_book/providers.dart';
import 'package:harcapp_core/song_book/song_book.dart';
import 'package:harcapp_core/chords/model/chord_notation.dart';
import 'package:harcapp_core/chords/widgets/chord_draw_bar.dart';
import 'package:harcapp_core/song_book/widgets/key_bar.dart';
import 'package:harcapp_core/song_book/widgets/song_widget_template.dart';
import 'package:harcapp_core/song_book/widgets/text_size_bar.dart';

import 'song_widget_test_utils.dart';

void main(){

  group('rozmiar tekstu', (){

    testWidgets('nowa wersja tej samej piosenki: rozmiar tekstu liczony od nowa', (tester) async {
      phoneView(tester);

      await pump(tester, testSong('Krótki wers'));
      await tester.pumpAndSettle();
      final double short = fontSize(tester);

      // Ten sam widżet, nowa piosenka z wersem, który się nie zmieści.
      await pump(tester, testSong('Bardzo długi wers piosenki, który na wąskim ekranie musi zmniejszyć czcionkę'));
      await tester.pumpAndSettle();
      expect(fontSize(tester), lessThan(short));

      await pump(tester, testSong('Krótki wers'));
      await tester.pumpAndSettle();
      expect(fontSize(tester), short);
    });

    testWidgets('nowa treść przy otwartym pasku: bez błędu, pasek od razu z nowym rozmiarem', (tester) async {
      phoneView(tester);
      await pump(tester, testSong('Krótki wers'));
      await tester.pumpAndSettle();
      final double short = fontSize(tester);

      await pinch(tester, 1);
      expect(sizeBar(), findsOneWidget);

      await pump(tester, testSong('Bardzo długi wers piosenki, który na wąskim ekranie musi zmniejszyć czcionkę'));
      expect(tester.takeException(), isNull);
      // Bęben z rozmiarem już w tej klatce (nie czeka na ułożenie treści).
      expect(find.descendant(of: find.byKey(const ValueKey('sizeBar')), matching: find.byType(TweenAnimationBuilder<double>)), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 200));
      expect(fontSize(tester), lessThan(short));
      expect(sizeBar(), findsOneWidget);
      expect(find.text(formatTextSize(fontSize(tester))), findsOneWidget);
    });

    testWidgets('rozmiar z przycisków -/+ przeżywa przeliczenie (np. po transpozycji)', (tester) async {
      phoneView(tester);

      final List<bool> minus = [];
      final List<bool> plus = [];
      final DisplayedSong song = testSong('Krótki wers');
      await pump(tester, song, onMinusTap: (_, changed) => minus.add(changed), onPlusTap: (_, changed) => plus.add(changed));
      await tester.pumpAndSettle();
      final TextSizeProvider sizes = template(tester).textSizeProvider;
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

      sizes.recalculate(song, chordsVisible: true);
      expect(fontSize(tester), initial - 2*TextSizeProvider.fontSizeStep);

      await tester.tap(find.byIcon(MdiIcons.plus));
      await tester.pump();
      expect(plus, [true]);
      expect(fontSize(tester), initial - TextSizeProvider.fontSizeStep);

      sizes.recalculate(song, chordsVisible: true);
      expect(fontSize(tester), initial - TextSizeProvider.fontSizeStep);
    });

  });

  group('pasek tonacji', (){

    Finder chip(String label) => find.descendant(of: find.byType(KeyBar), matching: find.text(label));

    /// Czy tonacja [label] jest obecna — ma pogrubiony podpis.
    bool current(WidgetTester tester, String label) => tester.widget<Text>(chip(label)).style!.fontWeight == weightBold;

    testWidgets('dotknięcie chwytów otwiera pasek; tonacja z paska: zapis, chwyty, powiadomienie', (tester) async {
      phoneView(tester);
      final TestUserStates states = TestUserStates();
      final List<int> transposed = [];
      await pump(tester, testSong('Wers', chords: 'a C', userStates: states), onTransposed: transposed.add);
      await tester.pumpAndSettle();
      expect(find.byType(KeyBar), findsNothing);

      await tester.tap(find.text('a C'));
      await settleKeyBar(tester);
      expect(find.byType(KeyBar), findsOneWidget);
      // Lista leniwa — widać tonacje wokół obecnej; pod nimi akordy w tej
      // tonacji (w czcionce testów mieści się jeden).
      expect(chip('−2'), findsOneWidget);
      expect(chip('g'), findsOneWidget);
      expect(chip('+2'), findsOneWidget);
      expect(chip('h'), findsOneWidget);

      await tester.tap(chip('+2'));
      await settleKeyBar(tester);
      expect(transposed, [2]);
      expect(states.chordShifts['own_1'], 2);
      expect(find.text('h D'), findsOneWidget);
      expect((current(tester, '+2'), current(tester, '0')), (true, false));

      await tester.tap(chip('0'));
      await settleKeyBar(tester);
      expect(transposed, [2, 0]);
      expect(find.text('a C'), findsOneWidget);

      // W dół: przesunięcie −2, zapisane jako 10.
      await tester.tap(chip('−2'));
      await settleKeyBar(tester);
      expect(states.chordShifts['own_1'], 10);
      expect(find.text('g B'), findsOneWidget);
      expect(current(tester, '−2'), isTrue);

      // Ta sama tonacja — nic.
      await tester.tap(chip('−2'));
      await settleKeyBar(tester);
      expect(transposed, [2, 0, 10]);

      await tester.tap(find.descendant(of: find.byType(KeyBar), matching: find.byIcon(MdiIcons.close)));
      await settleKeyBar(tester);
      expect(find.byType(KeyBar), findsNothing);
    });

    testWidgets('przycisk „Tonacja” otwiera pasek', (tester) async {
      phoneView(tester);
      await pump(tester, testSong('Wers', userStates: TestUserStates()));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(KeyIcon));
      await settleKeyBar(tester);
      expect(find.byType(KeyBar), findsOneWidget);
    });

    testWidgets('chwyty pod ekranem: dotknięcie przewija do paska, zamknięcie wraca', (tester) async {
      phoneView(tester);
      final String text = List<String>.generate(80, (int i) => 'Wers $i').join('\n');
      final String chords = List<String>.filled(80, 'a').join('\n');
      await pump(tester, testSong(text, chords: chords, userStates: TestUserStates()));
      await tester.pumpAndSettle();
      final ScrollPosition position = tester.state<ScrollableState>(find.byType(Scrollable).first).position;

      await tester.drag(find.text(text), const Offset(0, -1200));
      await tester.pumpAndSettle();
      final double reading = position.pixels;
      expect(find.byType(KeyIcon), findsNothing);

      final Rect chordsRect = tester.getRect(find.text(chords));
      await tester.tapAt(Offset(chordsRect.center.dx, 800));
      await settleKeyBar(tester);
      final Rect bar = tester.getRect(find.byType(KeyBar));
      expect(bar.top, moreOrLessEquals(0));

      await tester.tap(find.descendant(of: find.byType(KeyBar), matching: find.byIcon(MdiIcons.close)));
      await settleKeyBar(tester);
      expect(position.pixels, moreOrLessEquals(reading));
    });

    testWidgets('pasek pod przyklejonymi rysunkami chwytów', (tester) async {
      phoneView(tester);
      testSettings.chordsDrawShow = true;
      addTearDown(() => testSettings.chordsDrawShow = false);
      final String text = List<String>.generate(80, (int i) => 'Wers $i').join('\n');
      final String chords = List<String>.filled(80, 'a').join('\n');
      await pump(tester, testSong(text, chords: chords, userStates: TestUserStates()));
      await tester.pumpAndSettle();

      await tester.drag(find.text(text), const Offset(0, -1200));
      await tester.pumpAndSettle();
      final Rect chordsRect = tester.getRect(find.text(chords));
      await tester.tapAt(Offset(chordsRect.center.dx, 800));
      await settleKeyBar(tester);
      expect(tester.getRect(find.byType(KeyBar)).top, moreOrLessEquals(tester.getRect(find.byType(ChordDrawBar)).bottom));
    });

    testWidgets('przyciski na ekranie: bez przewijania; zamknięcie też nie przewija', (tester) async {
      phoneView(tester);
      final String text = List<String>.generate(80, (int i) => 'Wers $i').join('\n');
      final String chords = List<String>.filled(80, 'a').join('\n');
      await pump(tester, testSong(text, chords: chords, userStates: TestUserStates()));
      await tester.pumpAndSettle();
      final ScrollPosition position = tester.state<ScrollableState>(find.byType(Scrollable).first).position;

      await tester.tapAt(tester.getTopLeft(find.text(chords)) + const Offset(8, 8));
      await settleKeyBar(tester);
      expect(find.byType(KeyBar), findsOneWidget);
      expect(position.pixels, 0);

      // Przewinięte ręcznie po otwarciu — zamknięcie zostawia, gdzie jest.
      await tester.drag(find.text(text), const Offset(0, -100));
      await settleKeyBar(tester);
      final double scrolled = position.pixels;
      expect(scrolled, greaterThan(0));
      await tester.tap(find.descendant(of: find.byType(KeyBar), matching: find.byIcon(MdiIcons.close)));
      await settleKeyBar(tester);
      expect(position.pixels, scrolled);
    });

    testWidgets('inna piosenka zamyka pasek', (tester) async {
      phoneView(tester);
      final TestUserStates states = TestUserStates();
      await pump(tester, testSong('Wers', userStates: states));
      await tester.pumpAndSettle();
      await tester.tap(find.text('a'));
      await settleKeyBar(tester);
      expect(find.byType(KeyBar), findsOneWidget);

      await pump(tester, testSong('Wers', userStates: states, id: 'own_2'));
      await tester.pumpAndSettle();
      expect(find.byType(KeyBar), findsNothing);
    });

    testWidgets('dotknięcie chwytów przy pasku rozmiaru: pasek tonacji zamiast niego', (tester) async {
      phoneView(tester);
      await pump(tester, testSong('Wers', userStates: TestUserStates()));
      await tester.pumpAndSettle();
      await pinch(tester, 1);
      expect(find.byKey(const ValueKey<String>('sizeBar')), findsOneWidget);

      await tester.tap(find.text('a'));
      await settleKeyBar(tester);
      expect(find.byKey(const ValueKey<String>('sizeBar')), findsNothing);
      expect(find.byType(KeyBar), findsOneWidget);
    });

    testWidgets('pod przesunięciem akordy w tej tonacji, przesunięcie na środku', (tester) async {
      phoneView(tester);
      await pump(tester, testSong('Wers', userStates: TestUserStates()));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(KeyIcon));
      await settleKeyBar(tester);

      for(final (String offset, String hint) in [('−1', 'gis'), ('0', 'a'), ('+1', 'b')])
        expect(tester.getCenter(chip(hint)).dx, moreOrLessEquals(tester.getCenter(chip(offset)).dx));
      final Rect chipBox = tester.getRect(find.ancestor(of: chip('0'), matching: find.byType(InkWell)).first);
      final Rect label = tester.getRect(chip('0'));
      final Rect hint = tester.getRect(chip('a'));
      expect(label.center.dy, moreOrLessEquals(chipBox.center.dy));
      expect(chipBox.contains(hint.topLeft) && chipBox.contains(hint.bottomRight), isTrue);
      expect(hint.top, greaterThanOrEqualTo(label.bottom));
    });

    testWidgets('na końcach listy taki odstęp jak między kafelkami', (tester) async {
      phoneView(tester);
      await pump(tester, testSong('Wers', userStates: TestUserStates()));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(KeyIcon));
      await settleKeyBar(tester);

      Rect tile(String offset) => tester.getRect(find.ancestor(of: chip(offset), matching: find.byType(InkWell)).first);
      final double gap = tile('0').left - tile('−1').right;
      final Rect list = tester.getRect(find.descendant(of: find.byType(KeyBar), matching: find.byType(ListView)));
      final ScrollableState scrollable = tester.state<ScrollableState>(find.descendant(of: find.byType(KeyBar), matching: find.byType(Scrollable)));
      scrollable.position.jumpTo(0);
      await tester.pump();
      expect(tile('−5').left - list.left, moreOrLessEquals(gap));
      scrollable.position.jumpTo(scrollable.position.maxScrollExtent);
      await tester.pump();
      expect(list.right - tile('+6').right, moreOrLessEquals(gap));
    });

    testWidgets('przytrzymanie ♭♯: z powrotem do zapisanej tonacji', (tester) async {
      phoneView(tester);
      final TestUserStates states = TestUserStates()..chordShifts['own_1'] = 3;
      final List<int> transposed = [];
      await pump(tester, testSong('Wers', userStates: states), onTransposed: transposed.add);
      await tester.pumpAndSettle();
      expect(find.text('c'), findsOneWidget);

      await tester.longPress(find.byType(KeyIcon));
      await settleKeyBar(tester);
      expect(transposed, [0]);
      expect(find.text('a'), findsOneWidget);
      expect(find.byType(KeyBar), findsNothing);
    });

    testWidgets('pasek chowa się sam; wybór tonacji i przewijanie odliczają od nowa', (tester) async {
      phoneView(tester);
      await pump(tester, testSong('Wers', userStates: TestUserStates()));
      await tester.pumpAndSettle();

      /// Upływ czasu klatka po klatce — odliczanie i jego doładowanie idą.
      Future<void> wait(int seconds) async {
        for(int i = 0; i < seconds*10; i++) await tester.pump(const Duration(milliseconds: 100));
      }

      await tester.tap(find.text('a'));
      await wait(4);
      await tester.tap(chip('+1'));
      await wait(4);
      expect(find.byType(KeyBar), findsOneWidget);

      await tester.drag(find.byType(KeyBar), const Offset(-40, 0));
      await wait(4);
      expect(find.byType(KeyBar), findsOneWidget);

      await wait(2);
      expect(find.byType(KeyBar), findsNothing);
    });

    testWidgets('transpozycja z magazynu spoza 0–11', (tester) async {
      phoneView(tester);
      final TestUserStates states = TestUserStates()..chordShifts['own_1'] = 12;
      final List<int> transposed = [];
      await pump(tester, testSong('Wers', chords: 'a C', userStates: states), onTransposed: transposed.add);
      await tester.pumpAndSettle();
      await tester.tap(find.text('a C'));
      await settleKeyBar(tester);

      // 12 to zapisana tonacja: obecna, jej dotknięcie nic nie robi.
      expect(current(tester, '0'), isTrue);
      await tester.tap(chip('0'));
      await settleKeyBar(tester);
      expect(transposed, isEmpty);

      // −2 to obecna g: jej dotknięcie też nic.
      states.chordShifts['own_2'] = -2;
      await pump(tester, testSong('Wers', chords: 'a C', userStates: states, id: 'own_2'), onTransposed: transposed.add);
      await tester.pumpAndSettle();
      await tester.tap(find.text('g B'));
      await settleKeyBar(tester);
      expect(current(tester, '−2'), isTrue);
      await tester.tap(chip('−2'));
      await settleKeyBar(tester);
      expect(transposed, isEmpty);
      expect(states.chordShifts['own_2'], -2);
    });

    testWidgets('bez rozpoznanego akordu: tonacje podpisane przesunięciem', (tester) async {
      phoneView(tester);
      await pump(tester, testSong('Wers', chords: 'x2 |', userStates: TestUserStates()));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(KeyIcon));
      await settleKeyBar(tester);
      // Same przesunięcia, bez akordów pod nimi.
      expect(chip('+1'), findsOneWidget);
      expect(chip('−1'), findsOneWidget);
      expect(find.descendant(of: find.byType(KeyBar), matching: find.byWidgetPredicate((Widget widget) => widget is Text && !RegExp(r'^(0|[+−]\d)$').hasMatch(widget.data!))), findsNothing);
    });

    testWidgets('piosenka bez chwytów: bez paska', (tester) async {
      phoneView(tester);
      await pump(tester, testSong('Wers', chords: '', userStates: TestUserStates()));
      await tester.pumpAndSettle();
      expect(find.byType(KeyIcon), findsNothing);
    });

    testWidgets('dotknięcie chwytów, gdy pasek rozmiaru przykrył otwarty pasek tonacji', (tester) async {
      phoneView(tester);
      await pump(tester, testSong('Wers', userStates: TestUserStates()));
      await tester.pumpAndSettle();
      await tester.tap(find.text('a'));
      await settleKeyBar(tester);
      await pinch(tester, 1);
      expect(find.byKey(const ValueKey<String>('sizeBar')), findsOneWidget);

      await tester.tap(find.text('a'));
      await settleKeyBar(tester);
      expect(find.byKey(const ValueKey<String>('sizeBar')), findsNothing);
      expect(find.byType(KeyBar), findsOneWidget);
    });

    testWidgets('drugie dotknięcie chwytów nie gubi miejsca czytania', (tester) async {
      phoneView(tester);
      final String text = List<String>.generate(80, (int i) => 'Wers $i').join('\n');
      final String chords = List<String>.filled(80, 'a').join('\n');
      await pump(tester, testSong(text, chords: chords, userStates: TestUserStates()));
      await tester.pumpAndSettle();
      final ScrollPosition position = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
      await tester.drag(find.text(text), const Offset(0, -1200));
      await tester.pumpAndSettle();
      final double reading = position.pixels;

      final Rect chordsRect = tester.getRect(find.text(chords));
      await tester.tapAt(Offset(chordsRect.center.dx, 800));
      await tester.pump(const Duration(milliseconds: 150));
      await tester.tapAt(Offset(chordsRect.center.dx, 800));
      await settleKeyBar(tester);
      await tester.tapAt(Offset(chordsRect.center.dx, 800));
      await settleKeyBar(tester);

      await tester.tap(find.descendant(of: find.byType(KeyBar), matching: find.byIcon(MdiIcons.close)));
      await settleKeyBar(tester);
      expect(position.pixels, moreOrLessEquals(reading));
    });

    testWidgets('szersze chwyty po zmianie tonacji: rozmiar tekstu od nowa', (tester) async {
      phoneView(tester);
      await pump(tester, testSong('Wers', chords: 'C C C C C C', userStates: TestUserStates()));
      await tester.pumpAndSettle();
      final double before = fontSize(tester);

      await tester.tap(find.text('C C C C C C'));
      await settleKeyBar(tester);
      await tester.tap(chip('+1'));
      await settleKeyBar(tester);
      expect(find.text('Cis Cis Cis Cis Cis Cis'), findsOneWidget);
      expect(fontSize(tester), lessThan(before));
    });

    testWidgets('bez magazynu stanu albo z transposeOnChordTap: false — bez paska', (tester) async {
      phoneView(tester);
      await pump(tester, testSong('Wers'));
      await tester.pumpAndSettle();
      expect(find.byType(KeyIcon), findsNothing);
      await tester.tap(find.text('a'));
      await settleKeyBar(tester);
      expect(find.byType(KeyBar), findsNothing);

      await pump(tester, testSong('Wers', userStates: TestUserStates()), transposeOnChordTap: false);
      await tester.pumpAndSettle();
      expect(find.byType(KeyIcon), findsNothing);
      await tester.tap(find.text('a'));
      await settleKeyBar(tester);
      expect(find.byType(KeyBar), findsNothing);
    });

    testWidgets('schowane chwyty chowają pasek, pokazane — przywracają', (tester) async {
      phoneView(tester);
      await pump(tester, testSong('Wers', userStates: TestUserStates()));
      await tester.pumpAndSettle();
      await tester.tap(find.text('a'));
      await settleKeyBar(tester);
      expect(find.byType(KeyBar), findsOneWidget);

      addTearDown(() => testSettings.showChords = true);
      final ShowChordsProvider showChords = ShowChordsProvider.of(tester.element(find.byType(SongWidgetTemplate)));
      showChords.showChords = false;
      await settleKeyBar(tester);
      expect(find.byType(KeyBar), findsNothing);

      showChords.showChords = true;
      await settleKeyBar(tester);
      expect(find.byType(KeyBar), findsOneWidget);
    });

  });

  group('KeyBar', (){

    test('keyChordsOf: różne akordy w kolejności, sama pryma i dur/moll', (){
      List<String> names(String chords) => [for(final ChordSymbol chord in KeyBar.keyChordsOf(chords)) KeyBar.hintChordName(chord, 0)];
      expect(names('x2 | fis7 D fis a7 Dadd11 a'), ['fis', 'D', 'a']);
      expect(names('x2 |'), isEmpty);
      expect(names(''), isEmpty);
    });

    test('hintOf: pierwsze akordy przesunięte', (){
      final List<ChordSymbol> chords = KeyBar.keyChordsOf('a C G');
      expect(KeyBar.hintOf(chords, 2, 2), 'h D');
      expect(KeyBar.hintOf(chords, -1, 4), 'gis H Fis');
    });

    testWidgets('hintCountFor: tyle akordów, ile mieści się w każdej tonacji', (tester) async {
      // Czcionka testów: znak (i spacja) szeroki na rozmiar czcionki.
      const TextScaler half = TextScaler.linear(.5);
      // Kafelek mieści 58: „dis Fis Cis” (+6) to 55 — trzy; czwarty
      // („dis Fis Cis Ais”, 75) już nie, więc wszędzie po trzy.
      expect(KeyBar.hintCountFor(KeyBar.keyChordsOf('a C G E'), half), 3);
      expect(KeyBar.hintCountFor(KeyBar.keyChordsOf('a C G'), half), 3);
      expect(KeyBar.hintCountFor(KeyBar.keyChordsOf('C D'), half), 2);
      expect(KeyBar.hintCountFor(KeyBar.keyChordsOf('a'), half), 1);
      expect(KeyBar.hintCountFor(const [], half), 1);
      // Większy tekst — mniej.
      expect(KeyBar.hintCountFor(KeyBar.keyChordsOf('a C G'), TextScaler.noScaling), 1);
    });

    test('signedOffset i offsetLabel', (){
      expect([for(int shift = 0; shift < 12; shift++) KeyBar.signedOffset(shift)], [0, 1, 2, 3, 4, 5, 6, -5, -4, -3, -2, -1]);
      expect(KeyBar.offsetLabel(3), '+3');
      expect(KeyBar.offsetLabel(-2), '−2');
      expect(KeyBar.offsetLabel(0), '0');
    });

  });
}

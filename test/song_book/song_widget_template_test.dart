import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:harcapp_core/song_book/providers.dart';
import 'package:harcapp_core/song_book/song_book.dart';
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

  group('transpozycja z chwytów', (){

    testWidgets('dotknięcie: półton w górę, przytrzymanie: w dół; zapis i powiadomienie', (tester) async {
      phoneView(tester);
      final TestUserStates states = TestUserStates();
      final List<int> transposed = [];
      await pump(tester, testSong('Wers', userStates: states), onTransposed: transposed.add);
      await tester.pumpAndSettle();

      await tester.tap(find.text('a'));
      await tester.pumpAndSettle();
      expect(transposed, [1]);
      expect(states.chordShifts['own_1'], 1);
      expect(find.text('b'), findsOneWidget);

      await tester.longPress(find.text('b'));
      await tester.longPress(find.text('a'));
      await tester.pumpAndSettle();
      expect(transposed, [1, 0, 11]);
      expect(find.text('gis'), findsOneWidget);
    });

    testWidgets('szersze chwyty po transpozycji: rozmiar tekstu od nowa', (tester) async {
      phoneView(tester);
      await pump(tester, testSong('Wers', chords: 'C C C C C C', userStates: TestUserStates()));
      await tester.pumpAndSettle();
      final double before = fontSize(tester);

      await tester.tap(find.text('C C C C C C'));
      await tester.pumpAndSettle();
      expect(find.text('Cis Cis Cis Cis Cis Cis'), findsOneWidget);
      expect(fontSize(tester), lessThan(before));
    });

    testWidgets('bez magazynu stanu albo z transposeOnChordTap: false chwyty nie reagują', (tester) async {
      phoneView(tester);
      final List<int> transposed = [];
      await pump(tester, testSong('Wers'), onTransposed: transposed.add);
      await tester.pumpAndSettle();
      await tester.tap(find.text('a'));
      await tester.longPress(find.text('a'));
      await tester.pumpAndSettle();

      final TestUserStates states = TestUserStates();
      await pump(tester, testSong('Wers', userStates: states), transposeOnChordTap: false, onTransposed: transposed.add);
      await tester.pumpAndSettle();
      await tester.tap(find.text('a'));
      await tester.longPress(find.text('a'));
      await tester.pumpAndSettle();

      expect(transposed, isEmpty);
      expect(states.chordShifts, isEmpty);
      expect(find.text('a'), findsOneWidget);
    });

  });
}

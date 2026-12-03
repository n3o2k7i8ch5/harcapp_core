import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/comm_widgets/chord.dart';
import 'package:harcapp_core/comm_widgets/fretboard.dart';
import 'package:harcapp_core/comm_widgets/instrument_type.dart';
import 'package:harcapp_core/comm_widgets/playable_fretboard.dart';
import 'package:oktoast/oktoast.dart';

Widget app(Widget child) => OKToast(
  child: MaterialApp(
    theme: ThemeData(
      cardTheme: const CardThemeData(color: Colors.white),
      hintColor: Colors.grey,
      textTheme: const TextTheme(bodySmall: TextStyle(color: Colors.black)),
    ),
    home: Scaffold(body: SingleChildScrollView(child: child)),
  ),
);

void main() {
  testWidgets('a fretboard draws every chord of every instrument', (
    tester,
  ) async {
    final all = [
      for (final l in GChord.chordDrawableMap.values)
        for (final c in l) (c, 6),
      for (final c in UChord.chordDrawableMap.values) (c, 4),
      for (final c in MChord.chordDrawableMap.values) (c, 4),
    ];
    for (final (chord, strings) in all) {
      await tester.pumpWidget(
        app(Fretboard(height: 144, stringCount: strings, chord: chord)),
      );
      expect(tester.takeException(), isNull, reason: chord.name);
    }
  });

  testWidgets('an empty fretboard draws', (tester) async {
    await tester.pumpWidget(app(Fretboard(height: 144, stringCount: 6)));
    expect(tester.takeException(), isNull);
  });

  testWidgets('playable fretboard shows fingerings and moves between them', (
    tester,
  ) async {
    var variant = 0;
    Widget board() => app(
      StatefulBuilder(
        builder:
            (context, setState) => PlayableFretboard(
              instrument: InstrumentType.GUITAR,
              variants: GChord.chordDrawableMap['C']!,
              variant: variant,
              onVariantChanged: (v) => setState(() => variant = v),
            ),
      ),
    );
    await tester.pumpWidget(board());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byIcon(Icons.chevron_right), findsOneWidget);
    await tester.tap(find.byIcon(Icons.chevron_right));
    await tester.pumpAndSettle();
    expect(variant, 1);

    // The dialog form, flush, with no chord at all.
    await tester.pumpWidget(
      app(
        const PlayableFretboard(
          instrument: InstrumentType.UKULELE,
          variants: [],
          flush: true,
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });
}

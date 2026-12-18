import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/chords/model/chord.dart';
import 'package:harcapp_core/chords/widgets/fretboard.dart';
import 'package:harcapp_core/chords/model/instrument.dart';
import 'package:harcapp_core/chords/widgets/playable_fretboard.dart';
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
        for (final c in l) (c, InstrumentType.GUITAR),
      for (final c in UChord.chordDrawableMap.values)
        (c, InstrumentType.UKULELE),
      for (final c in MChord.chordDrawableMap.values)
        (c, InstrumentType.MANDOLIN),
    ];
    for (final (chord, instrument) in all) {
      await tester.pumpWidget(
        app(Fretboard(height: 144, instrument: instrument, chord: chord)),
      );
      expect(tester.takeException(), isNull, reason: chord.name);
    }
  });

  testWidgets('an empty fretboard draws', (tester) async {
    await tester.pumpWidget(app(Fretboard(height: 144, instrument: InstrumentType.GUITAR)));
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

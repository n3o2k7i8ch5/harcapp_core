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
  testWidgets('gryf rysuje każdy chwyt każdego instrumentu', (
    WidgetTester tester,
  ) async {
    final List<(Chord, InstrumentType)> all = <(Chord, InstrumentType)>[
      for (final List<GChord> l in GChord.chordDrawableMap.values)
        for (final GChord c in l) (c, InstrumentType.GUITAR),
      for (final UChord c in UChord.chordDrawableMap.values)
        (c, InstrumentType.UKULELE),
      for (final MChord c in MChord.chordDrawableMap.values)
        (c, InstrumentType.MANDOLIN),
    ];
    // Wszystkie gryfy w jednym [Stack] w małym widoku: każdy jest ułożony
    // i narysowany w jednej klatce bez rozdmuchiwania bufora obrazu.
    tester.view.physicalSize = const Size(250, 200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final List<Widget> boards = <Widget>[];
    for (int i = 0; i < all.length; i++) {
      final (Chord chord, InstrumentType instrument) = all[i];
      try {
        boards.add(
          Fretboard(
            key: ValueKey<String>('${instrument.name}:${chord.name}:$i'),
            height: 144,
            instrument: instrument,
            chord: chord,
          ),
        );
      } on Object catch (e, stack) {
        Error.throwWithStackTrace(
          TestFailure('${instrument.name}: ${chord.name} — $e'),
          stack,
        );
      }
    }
    await tester.pumpWidget(app(Stack(children: boards)));
    final Object? batchError = tester.takeException();
    if (batchError != null) {
      // Przy błędzie w grupie sprawdzamy po kolei, żeby wskazać winny chwyt.
      for (final (Chord chord, InstrumentType instrument) in all) {
        await tester.pumpWidget(
          app(Fretboard(height: 144, instrument: instrument, chord: chord)),
        );
        expect(
          tester.takeException(),
          isNull,
          reason: '${instrument.name}: ${chord.name}',
        );
      }
      expect(batchError, isNull);
    }
    expect(find.byType(Fretboard), findsNWidgets(all.length));
  });

  testWidgets('pusty gryf się rysuje', (WidgetTester tester) async {
    await tester.pumpWidget(
      app(Fretboard(height: 144, instrument: InstrumentType.GUITAR)),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('interaktywny gryf pokazuje chwyty i przełącza warianty', (
    WidgetTester tester,
  ) async {
    int variant = 0;
    Widget board() => app(
      StatefulBuilder(
        builder: (BuildContext context, StateSetter setState) => PlayableFretboard(
          instrument: InstrumentType.GUITAR,
          variants: GChord.chordDrawableMap['C']!,
          variant: variant,
          onVariantChanged: (int v) => setState(() => variant = v),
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

    // Wersja dialogowa, bez wcięć i bez wariantów chwytu.
    await tester.pumpWidget(
      app(
        const PlayableFretboard(
          instrument: InstrumentType.UKULELE,
          variants: <Chord>[],
          flush: true,
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });
}

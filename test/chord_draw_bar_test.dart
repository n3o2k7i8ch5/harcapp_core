import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/comm_widgets/chord.dart';
import 'package:harcapp_core/comm_widgets/chord_draw_bar.dart';
import 'package:harcapp_core/comm_widgets/instrument_type.dart';

Future<List<String>> shown(
  WidgetTester tester,
  String chords,
  InstrumentType instrument,
) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: ChordDrawBar(
          chords,
          instrumentType: instrument,
          showLabel: false,
        ),
      ),
    ),
  );
  return [
    for (final w in tester.widgetList<ChordWidget>(find.byType(ChordWidget)))
      w.chord!.name,
  ];
}

void main() {
  testWidgets('each chord once, skipping those with no diagram', (
    tester,
  ) async {
    expect(await shown(tester, 'C G\nC nope a7', InstrumentType.GUITAR), [
      'C',
      'G',
      'a7',
    ]);
  });

  testWidgets('a ukulele shows C7 as C, once', (tester) async {
    expect(await shown(tester, 'C C7 G', InstrumentType.UKULELE), ['C', 'G']);
    expect(
      tester.widget<ChordWidget>(find.byType(ChordWidget).first).strings,
      4,
    );
  });
}

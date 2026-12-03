import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/comm_widgets/chord.dart';

Iterable<Chord> allChords() sync* {
  for (final list in GChord.chordDrawableMap.values) yield* list;
  yield* UChord.chordDrawableMap.values;
  yield* MChord.chordDrawableMap.values;
}

void main() {
  test('every diagram says which finger presses each string', () {
    for (final c in allChords()) {
      final reason = '${c.name} bar ${c.bar} ${c.strings}';
      expect(c.fingers.length, c.strings.length, reason: reason);
      for (int s = 0; s < c.strings.length; s++) {
        expect(c.fingers[s], inInclusiveRange(0, 4), reason: reason);
        // A string with no fret is open, muted or under the barre.
        if (c.strings[s] == 0) expect(c.fingers[s], 0, reason: reason);
        // A pressed one has a finger, unless the barre presses it.
        else if (c.strings[s] != c.bar) expect(c.fingers[s], greaterThan(0), reason: reason);
      }
    }
  });

  test('shifting a diagram to its first fret keeps the fingers', () {
    const c = GChord('x', 3, [0, 0, 5, 5, 4, 0], [0, 0, 3, 4, 2, 0]);
    final shifted = c.shiftToFirstDot();
    expect(shifted.bar, 1);
    expect(shifted.strings, [0, 0, 3, 3, 2, 0]);
    expect(shifted.fingers, c.fingers);
    expect(shifted, isA<GChord>());
  });

  test('a diagram without a barre is shifted by its lowest fret', () {
    const c = UChord('x', 0, [0, 7, 8, 0], [0, 1, 2, 0]);
    expect(c.shiftToFirstDot().strings, [0, 1, 2, 0]);
    expect(const EmptyChord().shiftToFirstDot().strings, [0, 0, 0, 0, 0, 0]);
  });
}

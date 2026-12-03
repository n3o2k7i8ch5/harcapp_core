import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/comm_widgets/chord.dart';
import 'package:harcapp_core/comm_widgets/chord_lookup.dart';
import 'package:harcapp_core/comm_widgets/instrument_type.dart';

void main() {
  test('the small instruments drop the endings they lack', () {
    expect(chordNameOn('C7', InstrumentType.GUITAR), 'C7');
    expect(chordNameOn('c9+', InstrumentType.UKULELE), 'c');
    expect(chordNameOn('C9', InstrumentType.MANDOLIN), 'C');
    expect(chordNameOn('C7', InstrumentType.MANDOLIN), 'C7');
  });

  test('chords are found by name', () {
    expect(chordVariants('C7', InstrumentType.UKULELE).single, UChord.C);
    expect(chordVariants('c9+', InstrumentType.UKULELE).single, UChord.c);
    expect(chordVariants('C9', InstrumentType.MANDOLIN).single, MChord.C);
    expect(chordVariants('C7', InstrumentType.MANDOLIN).single, MChord.C7);
    expect(chordVariants('C', InstrumentType.GUITAR).length, greaterThan(1));
    expect(chordVariants('nope', InstrumentType.GUITAR), isEmpty);
  });

  test('chord names in text', () {
    expect(chordNamesInText('C  G\na7\n\n'), ['C', 'G', 'a7']);
    expect(chordNamesInText(' \n'), isEmpty);
    expect(chordsInText('C nope G', InstrumentType.GUITAR).map((c) => c.name), [
      'C',
      'G',
    ]);
  });
}

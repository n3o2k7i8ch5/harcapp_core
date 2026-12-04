import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/chords/model/chord.dart';
import 'package:harcapp_core/comm_widgets/chord_draw.dart';
import 'package:harcapp_core/comm_widgets/chord_normalizer.dart';
import 'package:harcapp_core/comm_widgets/chord_shifter.dart';

void main() {
  test('chords are transposed', () {
    expect(ChordShifter.run('C a\nd G7', 2), 'D h\ne A7');
    expect(ChordShifter.run('H Fis+ gis9', 1), 'C G+ a9');
    expect(ChordShifter.run('C', -1), 'H');
    expect(ChordShifter.run('C', 25), 'Cis');
    expect(ChordShifter.run('\nC  a\n\nG', 3), '\nDis c\n\nB');
  });

  test('chords it cannot draw become their root', () {
    expect(ChordShifter.run('Dadd11 Gsus4 Es', 0), 'D G E');
    expect(baseChord('cismaj7'), 'cis');
    expect(baseChord('Fisadd9'), 'Fis');
    expect(baseChord('xyz'), 'xyz');
    expect(isChordSupported('Cis7+'), isTrue);
    expect(isChordSupported('Es'), isFalse);
  });

  test('every chord of the book reads back as it was, and round the tones', () {
    for (final name in GChord.chordDrawableMap.keys) {
      expect(ChordShifter.run(name, 0), name);
      expect(ChordShifter.run(ChordShifter.run(name, 5), 7), name);
    }
  });

  test('a root is read only as it is spelled', () {
    expect(ChordDraw.decode('cis7').getChordName(0), 'cis7');
    expect(ChordDraw.decode('B').getChordName(1), 'H');
    expect(() => ChordDraw.decode('CIS'), throwsException);
    expect(() => ChordDraw.decode('Es'), throwsException);
    expect(() => ChordDraw.decode('X'), throwsException);
  });
}

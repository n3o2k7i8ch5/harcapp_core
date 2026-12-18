import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/chords/model/chord.dart';
import 'package:harcapp_core/chords/model/chord_transposition.dart';

void main() {
  test('chords are transposed', () {
    expect(transposeChords('C a\nd G7', 2), 'D h\ne A7');
    expect(transposeChords('H Fis+ gis9', 1), 'C G+ a9');
    expect(transposeChords('C', -1), 'H');
    expect(transposeChords('C', -13), 'H');
    expect(transposeChords('C', 25), 'Cis');
    expect(transposeChords('', 3), '');
  });

  test('lines are kept, spaces between chords come down to one', () {
    expect(transposeChords('\nC  a\n\nG', 3), '\nDis c\n\nB');
    expect(transposeChords('\n\nC\n\n', 1), '\n\nCis\n\n');
    expect(transposeChords('  C a  \n G ', 0), 'C a\nG');
  });

  test('chords outside the song book come down to their root, at their pitch',
      () {
    expect(transposeChords('Dadd11 Gsus4 Es', 0), 'D G Dis');
    expect(transposeChords('Es Am Amaj7', 1), 'E b B');
  });

  test('what is not a chord is left as it is', () {
    expect(transposeChords('C x2 G', 1), 'Cis x2 Gis');
    expect(transposeChords('C | G', 1), 'Cis | Gis');
    expect(transposeChords('C +', 1), 'Cis +');
  });

  test('every chord of the book reads back as it was, and round the tones', () {
    for (final name in GChord.chordDrawableMap.keys) {
      expect(transposeChords(name, 0), name);
      expect(transposeChords(transposeChords(name, 5), 7), name);
    }
  });
}

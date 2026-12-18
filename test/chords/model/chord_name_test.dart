import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/chords/model/chord.dart';
import 'package:harcapp_core/chords/model/chord_name.dart';

void main() {
  test('roots', () {
    expect(rootPitchClass('C'), 0);
    expect(rootPitchClass('cis7'), 1);
    expect(rootPitchClass('B'), 10);
    expect(rootPitchClass('H9'), 11);
    expect(rootPitchClass('Fis0'), 6);
    expect(rootPitchClass('Es'), 3);
    expect(rootPitchClass('Gsus4'), 7);
    expect(rootPitchClass('Esus4'), 4);
    expect(rootPitchClass('x'), isNull);
  });

  test('root names round the twelve tones', () {
    expect(chordRootName(1), 'Cis');
    expect(chordRootName(11, minor: true), 'h');
    expect(chordRootName(13), 'Cis');
    expect(chordRootName(-1), 'H');
    for (int pc = 0; pc < 12; pc++)
      expect(rootPitchClass(chordRootName(pc)), pc);
  });

  test('chord tones', () {
    expect(chordPitchClasses('a7'), {9, 0, 4, 7});
    expect(chordPitchClasses('Es'), {3, 7, 10});
    expect(chordPitchClasses('as'), {8, 11, 3});
    expect(chordPitchClasses('B'), {10, 2, 5});
    expect(chordPitchClasses('H0'), {11, 3, 6, 10});
    expect(chordPitchClasses('C+'), {0, 4, 8});
    expect(chordPitchClasses('a+'), isNull);
  });

  test('every chord of the book is understood', () {
    final names = {
      ...GChord.chordDrawableMap.keys,
      ...UChord.chordDrawableMap.keys,
      ...MChord.chordDrawableMap.keys,
    };
    for (final name in names)
      expect(chordPitchClasses(name), isNotNull, reason: name);
  });
}

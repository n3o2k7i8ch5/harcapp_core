import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/chords/model/chord.dart';
import 'package:harcapp_core/chords/model/chord_notation.dart';

void main() {
  test('root names round the twelve tones', () {
    expect(chordRootName(1), 'Cis');
    expect(chordRootName(11, minor: true), 'h');
    expect(chordRootName(13), 'Cis');
    expect(chordRootName(-1), 'H');
    for (int pc = 0; pc < 12; pc++)
      expect(ChordSymbol.tryParse(chordRootName(pc))!.rootPitchClass, pc);
  });

  test('a chord of the song book is read as it is spelled', () {
    final cis7 = ChordSymbol.tryParse('cis7')!;
    expect(cis7.rootPitchClass, 1);
    expect(cis7.minor, isTrue);
    expect(cis7.extension, '7');
    expect(cis7.toString(), 'cis7');
    expect(ChordSymbol.tryParse('H9')!.rootPitchClass, 11);
    expect(ChordSymbol.tryParse('C+')!.extension, '+');
    for (final name in ['CIS', 'Es', 'X', 'c+', 'Dadd11', 'x2', '|', '+', ''])
      expect(ChordSymbol.tryParse(name), isNull, reason: name);
  });

  test('a chord is transposed into a chord', () {
    final transposed = ChordSymbol.tryParse('B')!.transposed(1);
    expect(transposed, isA<ChordSymbol>());
    expect(transposed.toString(), 'H');
    expect(ChordSymbol.tryParse('Fis9+')!.transposed(-1).toString(), 'F9+');
    expect(ChordSymbol.tryParse('C+')!.transposed(2).toString(), 'D+');
    expect(ChordSymbol.tryParse('a7')!.transposed(-13).toString(), 'gis7');
  });

  test('any chord comes down to the song book, at the same pitch', () {
    String? simplified(String name) =>
        ChordSymbol.tryParseSimplified(name)?.toString();
    expect(simplified('Dadd11'), 'D');
    expect(simplified('Gsus4'), 'G');
    expect(simplified('Esus4'), 'E');
    expect(simplified('cismaj7'), 'cis');
    expect(simplified('Amaj7'), 'A');
    expect(simplified('as'), 'gis');
    expect(simplified('a+'), 'a');
    expect(simplified('xyz'), isNull);
    expect(simplified('|'), isNull);
  });

  test('simplifying keeps an ending the song book knows', () {
    String? simplified(String name) =>
        ChordSymbol.tryParseSimplified(name)?.toString();
    expect(simplified('Es7'), 'Dis7');
    expect(simplified('Es'), 'Dis');
    expect(simplified('Am7'), 'a7');
    expect(simplified('Am'), 'a');
    expect(simplified('Hm7'), 'h7');
    expect(simplified('Esm7'), 'dis7');
    expect(simplified('As9+'), 'Gis9+');
    expect(simplified('Es+'), 'Dis+');
  });

  test('a sharp may wait for its s in a pattern that allows it', () {
    bool whole(String pattern, String s) => RegExp('^$pattern\$').hasMatch(s);
    expect(whole(chordSymbolPattern(), 'Ci'), isFalse);
    expect(whole(chordSymbolPattern(sharp: 'is?'), 'Ci'), isTrue);
    expect(whole(chordSymbolPattern(sharp: 'is?'), 'ci+'), isFalse);
    expect(whole(chordSymbolPattern(sharp: 'is?'), 'ci7+'), isTrue);
  });

  test('chord tones', () {
    Set<int>? tones(String name) => ChordSymbol.tryParse(name)?.pitchClasses;
    expect(tones('a7'), {9, 0, 4, 7});
    expect(tones('gis'), {8, 11, 3});
    expect(tones('B'), {10, 2, 5});
    expect(tones('H0'), {11, 3, 6, 10});
    expect(tones('C+'), {0, 4, 8});
    expect(tones('c9+'), isNull);
    expect(tones('C8'), isNull);
    expect(ChordSymbol.tryParseSimplified('Es')!.pitchClasses, {3, 7, 10});
  });

  test('every chord of the book is a chord symbol with known tones', () {
    final names = {
      ...GChord.chordDrawableMap.keys,
      ...UChord.chordDrawableMap.keys,
      ...MChord.chordDrawableMap.keys,
    };
    for (final name in names)
      expect(ChordSymbol.tryParse(name)?.pitchClasses, isNotNull, reason: name);
  });
}

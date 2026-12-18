import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/chords/model/chord.dart';
import 'package:harcapp_core/chords/model/chord_symbol.dart';

void main() {
  test('a chord of the song book is read as it is spelled', () {
    expect(ChordSymbol.tryParse('cis7')!.transposed(0), 'cis7');
    expect(ChordSymbol.tryParse('B')!.transposed(1), 'H');
    expect(ChordSymbol.tryParse('Fis9+')!.transposed(-1), 'F9+');
    expect(ChordSymbol.tryParse('C+')!.transposed(2), 'D+');
    for (final name in ['CIS', 'Es', 'X', 'c+', 'Dadd11', 'x2', '|', '+', ''])
      expect(ChordSymbol.tryParse(name), isNull, reason: name);
  });

  test('every chord of the book is a chord symbol', () {
    for (final name in GChord.chordDrawableMap.keys)
      expect(ChordSymbol.tryParse(name), isNotNull, reason: name);
  });

  test('any chord comes down to its root at the same pitch', () {
    String? root(String token) => ChordSymbol.tryParseRoot(token)?.transposed(0);
    expect(root('Dadd11'), 'D');
    expect(root('Gsus4'), 'G');
    expect(root('Esus4'), 'E');
    expect(root('cismaj7'), 'cis');
    expect(root('Es'), 'Dis');
    expect(root('as'), 'gis');
    expect(root('Am'), 'a');
    expect(root('Esm7'), 'dis');
    expect(root('Amaj7'), 'A');
    expect(root('xyz'), isNull);
    expect(root('|'), isNull);
  });

  test('the typing pattern lets a sharp wait for its s', () {
    bool whole(String pattern, String s) => RegExp('^$pattern\$').hasMatch(s);
    expect(whole(chordSymbolPattern(), 'Ci'), isFalse);
    expect(whole(chordSymbolPattern(typing: true), 'Ci'), isTrue);
    expect(whole(chordSymbolPattern(typing: true), 'ci+'), isFalse);
    expect(whole(chordSymbolPattern(typing: true), 'ci7+'), isTrue);
  });
}

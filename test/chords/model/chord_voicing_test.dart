import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/chords/model/chord.dart';
import 'package:harcapp_core/chords/model/chord_notation.dart';
import 'package:harcapp_core/chords/model/chord_voicing.dart';
import 'package:harcapp_core/chords/model/instrument.dart';

ChordVoicing guitar(Chord c) =>
    ChordVoicing.fromChord(c, InstrumentType.GUITAR);

void main() {
  test('each instrument is tuned for all its strings', () {
    for (final i in InstrumentType.values)
      expect(i.openStringsMidi.length, i.stringCount);
    expect(InstrumentType.GUITAR.stringCount, 6);
    expect(InstrumentType.UKULELE.stringCount, 4);
    expect(InstrumentType.MANDOLIN.next, InstrumentType.GUITAR);
    expect(
      intToInstrumentType(instrumentTypeToInt(InstrumentType.UKULELE)),
      InstrumentType.UKULELE,
    );
    expect(intToInstrumentType(7), InstrumentType.GUITAR);
  });

  test('common guitar voicings', () {
    expect(guitar(GChord.C_1).frets, [null, 3, 2, 0, 1, 0]);
    expect(guitar(GChord.chordDrawableMap['D']![0]).frets, [
      null,
      null,
      0,
      2,
      3,
      2,
    ]);
    expect(guitar(GChord.chordDrawableMap['G']![0]).frets.first, 3);
    expect(guitar(GChord.chordDrawableMap['e']![0]).frets, [0, 2, 2, 0, 0, 0]);
  });

  test('the ukulele is re-entrant', () {
    final c = ChordVoicing.fromChord(UChord.C, InstrumentType.UKULELE); // 0003
    expect([for (int s = 0; s < 4; s++) c.midi(s)], [67, 60, 64, 72]);
  });

  test('guitar: open strings sound chord notes and the bass is the root', () {
    final bad = <String>[];
    for (final list in GChord.chordDrawableMap.values)
      for (final c in list) {
        final v = guitar(c);
        final symbol = ChordSymbol.tryParse(c.name)!;
        final tones = symbol.pitchClasses!;
        final root = symbol.rootPitchClass;
        final sounding = [
          for (int s = 0; s < 6; s++)
            if (!v.isMuted(s)) s,
        ];
        for (final s in sounding)
          if (v.frets[s] == 0 && !tones.contains(v.midi(s)! % 12))
            bad.add('${c.name} ${v.frets}: open string ${s + 1}');
        // Inversions are kept when the root is only on the top two strings.
        final firstRoot = sounding.firstWhere(
          (s) => v.midi(s)! % 12 == root,
          orElse: () => 99,
        );
        if (firstRoot <= 3 && sounding.first != firstRoot)
          bad.add('${c.name} ${v.frets}: bass not root');
      }
    expect(bad, isEmpty, reason: bad.join('\n'));
  });

  test('major seventh and suspended second diagrams sound their own notes', () {
    for (final name in [
      'D0',
      'G0',
      'H0',
      'D7+',
      'G7+',
      'H7+',
      'F2',
      'Fis2',
      'Gis2',
      'f2',
      'fis2',
      'gis2',
    ])
      for (final c in GChord.chordDrawableMap[name]!) {
        final v = guitar(c);
        final tones = ChordSymbol.tryParse(name)!.pitchClasses!;
        final sounding = {
          for (int s = 0; s < 6; s++)
            if (!v.isMuted(s)) v.midi(s)! % 12,
        };
        expect(
          sounding.difference(tones),
          isEmpty,
          reason: '$name ${c.strings}',
        );
        expect(
          tones.difference(sounding).length,
          lessThanOrEqualTo(1),
          reason: '$name ${c.strings}',
        );
      }
  });
}

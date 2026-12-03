import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/comm_widgets/chord.dart';
import 'package:harcapp_core/comm_widgets/chord_sound.dart';
import 'package:harcapp_core/comm_widgets/chord_voicing.dart';
import 'package:harcapp_core/comm_widgets/instrument_type.dart';
import 'package:harcapp_core/comm_widgets/strum_plan.dart';

/// The prefix of this package's assets in the bundle of an app that uses it.
const String package = 'packages/harcapp_core/';

Iterable<(Chord, InstrumentType)> allChords() sync* {
  for (final list in GChord.chordDrawableMap.values)
    for (final c in list) yield (c, InstrumentType.GUITAR);
  for (final c in UChord.chordDrawableMap.values)
    yield (c, InstrumentType.UKULELE);
  for (final c in MChord.chordDrawableMap.values)
    yield (c, InstrumentType.MANDOLIN);
}

ChordVoicing guitar(Chord c) =>
    ChordVoicing.fromChord(c, InstrumentType.GUITAR);

/// The recording of each string that sounds in [c] on [type].
Iterable<(int, String)> recordings(Chord c, InstrumentType type) sync* {
  final v = ChordVoicing.fromChord(c, type);
  for (int s = 0; s < v.stringCount; s++) {
    final midi = v.midi(s);
    if (midi != null) yield (midi, recordingOf(type, midi).asset);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('strum plan', () {
    final d = guitar(GChord.chordDrawableMap['D']![0]); // xx0232
    final down = strumPlan(d, StrumStyle.down);
    expect(down.map((n) => n.string), [2, 3, 4, 5]);
    // The pick crosses the two muted strings before the first that sounds.
    expect(down.first.at, greaterThan(Duration.zero));
    for (int i = 1; i < down.length; i++)
      expect(down[i].at, greaterThan(down[i - 1].at));

    final picked = strumPlan(d, StrumStyle.arpeggio);
    expect(picked.first.at, Duration.zero);
    expect(picked.last.at, greaterThan(const Duration(milliseconds: 500)));
  });

  test('strum plan is repeatable and in range', () {
    final d = guitar(GChord.chordDrawableMap['D']![0]);
    for (final style in StrumStyle.values) {
      final a = strumPlan(d, style, seed: 3), b = strumPlan(d, style, seed: 3);
      expect(
        [for (final n in a) (n.string, n.at, n.velocity)],
        [for (final n in b) (n.string, n.at, n.velocity)],
      );
      for (final n in a) expect(n.velocity, inInclusiveRange(0, 1));
    }
    // Picking string by string skips a muted string without a gap.
    final picked = strumPlan(d, StrumStyle.arpeggio);
    expect(
      picked[1].at - picked[0].at,
      lessThan(const Duration(milliseconds: 300)),
    );
  });

  test('every sound has a file', () {
    for (final (c, type) in allChords())
      for (final (midi, asset) in recordings(c, type)) {
        expect(asset, startsWith(package), reason: '${c.name} $midi');
        expect(
          File(asset.substring(package.length)).existsSync(),
          isTrue,
          reason: '${c.name} $midi',
        );
      }
  });

  test('every sound loads from the bundle by its name', () async {
    // Only what the pubspec declares is in the bundle.
    final assets = {
      for (final (c, type) in allChords())
        for (final (_, asset) in recordings(c, type)) asset,
    };
    for (final asset in assets)
      expect(
        (await rootBundle.load(asset)).lengthInBytes,
        isPositive,
        reason: asset,
      );
  });
}

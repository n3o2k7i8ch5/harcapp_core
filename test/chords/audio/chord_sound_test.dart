import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/audio/fake_audio_engine.dart';
import 'package:harcapp_core/audio/playback.dart';
import 'package:harcapp_core/audio/sample_player.dart';
import 'package:harcapp_core/chords/audio/chord_score.dart';
import 'package:harcapp_core/chords/audio/chord_sound.dart';
import 'package:harcapp_core/chords/model/chord.dart';
import 'package:harcapp_core/chords/model/chord_voicing.dart';
import 'package:harcapp_core/chords/model/instrument.dart';
import 'package:harcapp_core/chords/model/strum_plan.dart';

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

    // Back up: treble first, the muted bass strings last, so no wait.
    final up = strumPlan(d, StrumStyle.up);
    expect(up.map((n) => n.string), [5, 4, 3, 2]);
    expect(up.first.at, Duration.zero);
    expect(up.last.at, lessThan(down.last.at));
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

  test('każdy dźwięk ma plik na dysku i wczytuje się z zasobów paczki', () async {
    final Set<String> assets = <String>{};
    for (final (Chord c, InstrumentType type) in allChords()) {
      for (final (int midi, String asset) in recordings(c, type)) {
        expect(asset, startsWith(package), reason: '${c.name} $midi');
        assets.add(asset);
      }
    }
    expect(assets, isNotEmpty);
    for (final String asset in assets) {
      expect(
        File(asset.substring(package.length)).existsSync(),
        isTrue,
        reason: asset,
      );
    }
    // W paczce dostępne jest tylko to, co deklaruje pubspec.
    for (final String asset in assets) {
      expect(
        (await rootBundle.load(asset)).lengthInBytes,
        isPositive,
        reason: asset,
      );
    }
  });

  test('a mandolin string sounds twice, a hair apart', () {
    final c = ChordVoicing.fromChord(
      MChord.chordDrawableMap['C']!,
      InstrumentType.MANDOLIN,
    );
    final single = strumScore(guitar(GChord.chordDrawableMap['C']![0]),
        StrumStyle.down);
    final doubled = strumScore(c, StrumStyle.down);
    expect(single.notes.length, single.hits.length);
    expect(doubled.notes.length, 2 * doubled.hits.length);
    final (first, second) = (doubled.notes[0], doubled.notes[1]);
    expect(first.asset, second.asset);
    expect(second.at - first.at, const Duration(milliseconds: 3));
    expect(first.speed, greaterThan(second.speed));
  });

  test('a progression strums each chord a step apart and rings out', () {
    final c = guitar(GChord.chordDrawableMap['C']![0]);
    final g = guitar(GChord.chordDrawableMap['G']![0]);
    const step = Duration(seconds: 1);
    final score = progressionScore([c, g, c], step);
    expect(score.chordStarts, [Duration.zero, step, step * 2]);
    expect(score.end, greaterThan(step * 2));
    // A chord rings until the next one; the last one longer.
    final firstChord = score.notes.first;
    expect(firstChord.at + firstChord.length!, step);
    final last = score.notes.last;
    expect(last.at + last.length!, score.end);
    expect(
      score.hits.map((h) => h.$2.voicing).toSet(),
      {c, g},
    );
  });

  testWidgets('a strum cuts a progression off, and every hit is told', (
    tester,
  ) async {
    final sound = ChordSound(SamplePlayer(FakeAudioEngine()));
    final c = guitar(GChord.chordDrawableMap['C']![0]);
    final hits = <int>[];
    final listening = sound.hits.listen((h) => hits.add(h.string));
    final chords = <int>[];
    final progression = sound.playProgression(
      [c, c],
      step: const Duration(seconds: 1),
      onChord: chords.add,
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(chords, [0]);
    // x32010: the five strings that sound, bass first.
    expect(hits, [1, 2, 3, 4, 5]);

    final strum = sound.strum(c, StrumStyle.down);
    expect(await progression.done, isA<PlaybackCutOff>());
    await tester.pump(const Duration(seconds: 3));
    expect(chords, [0]);
    expect(await strum.done, isA<PlaybackFinished>());
    listening.cancel();
  });
}

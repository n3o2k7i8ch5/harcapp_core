import 'dart:async';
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

/// Prefiks zasobów tej paczki w paczce aplikacji, która z niej korzysta.
const String package = 'packages/harcapp_core/';

Iterable<(Chord, InstrumentType)> allChords() sync* {
  for (final List<GChord> list in GChord.chordDrawableMap.values)
    for (final GChord c in list) yield (c, InstrumentType.GUITAR);
  for (final UChord c in UChord.chordDrawableMap.values)
    yield (c, InstrumentType.UKULELE);
  for (final MChord c in MChord.chordDrawableMap.values)
    yield (c, InstrumentType.MANDOLIN);
}

ChordVoicing guitar(Chord c) =>
    ChordVoicing.fromChord(c, InstrumentType.GUITAR);

/// Nagranie każdej brzmiącej struny w chwycie [c] na instrumencie [type].
Iterable<(int, String)> recordings(Chord c, InstrumentType type) sync* {
  final ChordVoicing v = ChordVoicing.fromChord(c, type);
  for (int s = 0; s < v.stringCount; s++) {
    final int? midi = v.midi(s);
    if (midi != null) yield (midi, recordingOf(type, midi).asset);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('plan bicia: w dół, arpeggio i w górę', () {
    final ChordVoicing d = guitar(GChord.chordDrawableMap['D']![0]); // xx0232
    final List<StrumNote> down = strumPlan(d, StrumStyle.down);
    expect(down.map((StrumNote n) => n.string), <int>[2, 3, 4, 5]);
    // Kostka mija dwie tłumione struny przed pierwszą brzmiącą.
    expect(down.first.at, greaterThan(Duration.zero));
    for (int i = 1; i < down.length; i++)
      expect(down[i].at, greaterThan(down[i - 1].at));

    final List<StrumNote> picked = strumPlan(d, StrumStyle.arpeggio);
    expect(picked.first.at, Duration.zero);
    expect(picked.last.at, greaterThan(const Duration(milliseconds: 500)));

    // W górę: najpierw wiolinowe, tłumione basy na końcu — bez opóźnienia na starcie.
    final List<StrumNote> up = strumPlan(d, StrumStyle.up);
    expect(up.map((StrumNote n) => n.string), <int>[5, 4, 3, 2]);
    expect(up.first.at, Duration.zero);
    expect(up.last.at, lessThan(down.last.at));
  });

  test('plan bicia jest powtarzalny, a siła uderzeń mieści się w zakresie', () {
    final ChordVoicing d = guitar(GChord.chordDrawableMap['D']![0]);
    for (final StrumStyle style in StrumStyle.values) {
      final List<StrumNote> a = strumPlan(d, style, seed: 3);
      final List<StrumNote> b = strumPlan(d, style, seed: 3);
      expect(
        <(int, Duration, double)>[for (final StrumNote n in a) (n.string, n.at, n.velocity)],
        <(int, Duration, double)>[for (final StrumNote n in b) (n.string, n.at, n.velocity)],
      );
      for (final StrumNote n in a) expect(n.velocity, inInclusiveRange(0, 1));
    }
    // Arpeggio struna po strunie omija tłumioną bez przerwy.
    final List<StrumNote> picked = strumPlan(d, StrumStyle.arpeggio);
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

  test('struna mandoliny brzmi podwójnie, z minimalnym przesunięciem', () {
    final ChordVoicing c = ChordVoicing.fromChord(
      MChord.chordDrawableMap['C']!,
      InstrumentType.MANDOLIN,
    );
    final ChordScore single = strumScore(
      guitar(GChord.chordDrawableMap['C']![0]),
      StrumStyle.down,
    );
    final ChordScore doubled = strumScore(c, StrumStyle.down);
    expect(single.notes.length, single.hits.length);
    expect(doubled.notes.length, 2 * doubled.hits.length);
    final (ScoreNote first, ScoreNote second) = (
      doubled.notes[0],
      doubled.notes[1],
    );
    expect(first.asset, second.asset);
    expect(second.at - first.at, const Duration(milliseconds: 3));
    expect(first.speed, greaterThan(second.speed));
  });

  test('progresja uderza kolejne chwyty co krok i pozwala im wybrzmieć', () {
    final ChordVoicing c = guitar(GChord.chordDrawableMap['C']![0]);
    final ChordVoicing g = guitar(GChord.chordDrawableMap['G']![0]);
    const Duration step = Duration(seconds: 1);
    final ChordScore score = progressionScore(<ChordVoicing>[c, g, c], step);
    expect(score.chordStarts, <Duration>[Duration.zero, step, step * 2]);
    expect(score.end, greaterThan(step * 2));
    // Chwyt wybrzmiewa do kolejnego, a ostatni dłużej.
    final ScoreNote firstChord = score.notes.first;
    expect(firstChord.at + firstChord.length!, step);
    final ScoreNote last = score.notes.last;
    expect(last.at + last.length!, score.end);
    expect(
      score.hits.map(((Duration, StringHit) h) => h.$2.voicing).toSet(),
      <ChordVoicing>{c, g},
    );
  });

  testWidgets('bicie przerywa progresję, a każde uderzenie struny jest zgłaszane', (
    WidgetTester tester,
  ) async {
    final ChordSound sound = ChordSound(SamplePlayer(FakeAudioEngine()));
    final ChordVoicing c = guitar(GChord.chordDrawableMap['C']![0]);
    final List<int> hits = <int>[];
    final StreamSubscription<StringHit> listening =
        sound.hits.listen((StringHit h) => hits.add(h.string));
    final List<int> chords = <int>[];
    final Playback progression = sound.playProgression(
      <ChordVoicing>[c, c],
      step: const Duration(seconds: 1),
      onChord: chords.add,
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(chords, <int>[0]);
    // x32010: pięć brzmiących strun, od basów.
    expect(hits, <int>[1, 2, 3, 4, 5]);

    final Playback strum = sound.strum(c, StrumStyle.down);
    expect(await progression.done, isA<PlaybackCutOff>());
    await tester.pump(const Duration(seconds: 3));
    expect(chords, <int>[0]);
    expect(await strum.done, isA<PlaybackFinished>());
    listening.cancel();
  });
}

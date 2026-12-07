import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/audio/fake_audio_engine.dart';
import 'package:harcapp_core/audio/playback.dart';
import 'package:harcapp_core/audio/sample_player.dart';

void main() {
  late FakeAudioEngine engine;
  late SamplePlayer player;

  setUp(() {
    engine = FakeAudioEngine(sampleLength: const Duration(seconds: 2));
    player = SamplePlayer(engine);
  });

  Playback play(Score score) => Playback(score, player: player);

  testWidgets('a piece plays out, cues on time, and lets its samples go', (
    tester,
  ) async {
    final cued = <int>[];
    final playback = play(
      Score(
        const [
          ScoreNote('a', Duration.zero),
          ScoreNote('b', Duration(seconds: 1), length: Duration(seconds: 1)),
        ],
        cues: [
          (Duration.zero, () => cued.add(0)),
          (const Duration(seconds: 1), () => cued.add(1)),
        ],
      ),
    );
    PlaybackEnd? end;
    playback.done.then((e) => end = e);

    await tester.pump();
    expect(engine.started, ['a', 'b']);
    expect(engine.loaded, {'a', 'b'});
    await tester.pump(const Duration(milliseconds: 1100));
    expect(cued, [0, 1]);
    expect(end, isNull);

    // By default it ends when the last note has faded: 'a' rings for its
    // two seconds, 'b' stops after its one and fades.
    await tester.pump(const Duration(seconds: 1));
    expect(end, isA<PlaybackFinished>());
    expect(engine.damped, 0);
    await tester.pump();
    expect(engine.loaded, isEmpty);
  });

  testWidgets('stopped or cut off, it silences and calls no more cues', (
    tester,
  ) async {
    final cued = <int>[];
    final stopped = play(
      Score(const [ScoreNote('a', Duration.zero)], cues: [
        (const Duration(seconds: 1), () => cued.add(1)),
      ]),
    );
    await tester.pump();
    stopped.stop();
    final cutOff = play(const Score([ScoreNote('a', Duration.zero)]));
    await tester.pump();
    cutOff.cutOff();

    expect(await stopped.done, isA<PlaybackStopped>());
    expect(await cutOff.done, isA<PlaybackCutOff>());
    expect(engine.damped, 2);
    await tester.pump(const Duration(seconds: 2));
    expect(cued, isEmpty);
  });

  testWidgets('a piece that cannot load fails with the reason', (
    tester,
  ) async {
    engine.loadError = 'broken file';
    final playback = play(const Score([ScoreNote('a', Duration.zero)]));
    await tester.pump();
    final end = await playback.done;
    expect(end, isA<PlaybackFailed>());
    expect((end as PlaybackFailed).reason, contains('broken file'));

    // A failed load is tried again the next time.
    engine.loadError = null;
    final again = play(const Score([ScoreNote('a', Duration.zero)]));
    await tester.pump();
    expect(engine.started, ['a']);
    again.stop();
  });

  testWidgets('a sample stays loaded while anyone holds it', (tester) async {
    final board = player.hold(['a', 'b']);
    await tester.pump();
    final playback = play(const Score([ScoreNote('a', Duration.zero)]));
    await tester.pump();
    board.release();
    await tester.pump();
    // The piece still holds 'a'.
    expect(engine.loaded, {'a'});
    playback.stop();
    await tester.pump();
    expect(engine.loaded, isEmpty);
  });

  testWidgets('the output device runs while anything is held', (tester) async {
    final shown = player.hold(['a']);
    await tester.pump();
    expect(engine.running, isTrue);

    // A piece playing holds too: its end does not stop the device.
    final playback = play(const Score([ScoreNote('a', Duration.zero)]));
    await tester.pump();
    playback.stop();
    await tester.pump();
    expect(engine.running, isTrue);

    shown.release();
    await tester.pump();
    expect(engine.running, isFalse);

    // Held again: running again; an empty lease is enough.
    final screen = player.hold(const []);
    await tester.pump();
    expect(engine.running, isTrue);
    screen.release();
    // Released twice counts once.
    screen.release();
    await tester.pump();
    expect(engine.running, isFalse);
  });
}

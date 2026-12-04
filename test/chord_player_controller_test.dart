import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/audio/fake_audio_engine.dart';
import 'package:harcapp_core/audio/sample_player.dart';
import 'package:harcapp_core/chords/audio/chord_sound.dart';
import 'package:harcapp_core/chords/model/instrument.dart';
import 'package:harcapp_core/chords/widgets/chord_player/chord_player_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  ChordPlayerController player(List<String> names, {String? selected}) =>
      ChordPlayerController(
        names,
        instrument: InstrumentType.GUITAR,
        selected: selected,
        sound: ChordSound(SamplePlayer(FakeAudioEngine())),
      );

  test('another chord is shown instead of one of the progression', () {
    final p = player(['C', 'G', 'a'], selected: 'G');
    expect((p.index, p.name, p.otherChord), (1, 'G', null));

    p.showOther('D7');
    expect((p.index, p.name, p.otherChord), (null, 'D7', 'D7'));
    expect(p.variants.first.name, 'D7');

    // Even one the progression has: it is still another chord.
    p.showOther('C');
    expect((p.index, p.name, p.otherChord), (null, 'C', 'C'));

    // A chord of the progression takes it back.
    p.showAt(2);
    expect((p.index, p.name, p.otherChord), (2, 'a', null));
    p.dispose();
  });

  test('a chord the instrument has no diagram of is not shown', () {
    final p = player(['C']);
    p.showOther('X');
    expect((p.index, p.otherChord), (0, null));
    p.dispose();
  });

  test('from another chord, the arrows go to the ends', () {
    final p = player(['C', 'G', 'a']);
    p.showOther('D');
    p.move(1);
    expect(p.index, 0);
    p.showOther('D');
    p.move(-1);
    expect(p.index, 2);
    p.dispose();
  });

  test('playing from another chord starts the progression over', () {
    final p = player(['C', 'G', 'a'], selected: 'a');
    p.showOther('D');
    p.play();
    expect((p.playing, p.index, p.otherChord), (true, 0, null));
    p.dispose();
  });

  test('new chords keep the chord shown when they still have it', () {
    final p = player(['C', 'G', 'a'], selected: 'G');
    p.names = ['a', 'G'];
    expect((p.index, p.name), (1, 'G'));
    p.names = ['a', 'e'];
    expect((p.index, p.name), (0, 'a'));

    // Another chord stays.
    p.showOther('D');
    p.names = ['F'];
    expect((p.index, p.name), (null, 'D'));
    expect(p.playlist, ['F']);
    p.dispose();
  });

  test('no chords: nothing to show, until another chord', () {
    final p = player([]);
    expect((p.index, p.name), (null, null));
    p.showOther('E');
    expect((p.index, p.name), (null, 'E'));
    p.dispose();
  });

  test('another instrument drops another chord it has no diagram of', () {
    final p = player(['C', 'G']);
    p.showOther('h0');
    p.instrument = InstrumentType.UKULELE;
    expect(p.otherChord, 'h0');
    // The mandolin has no h0.
    p.instrument = InstrumentType.MANDOLIN;
    expect(p.otherChord, isNull);
    expect(p.index, 0);
    p.dispose();
  });

  test('the fingering chosen is kept per instrument', () {
    final p = player(['C']);
    expect(p.variants.length, greaterThan(1));
    p.variant = 1;
    p.instrument = InstrumentType.UKULELE;
    expect(p.variant, 0);
    p.instrument = InstrumentType.GUITAR;
    expect(p.variant, 1);
    // Beyond the fingerings there are: the last one.
    p.variant = 99;
    expect(p.variant, p.variants.length - 1);
    p.dispose();
  });
}

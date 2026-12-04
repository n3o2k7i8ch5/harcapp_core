import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/audio/fake_audio_engine.dart';
import 'package:harcapp_core/audio/sample_player.dart';
import 'package:harcapp_core/chords/audio/chord_sound.dart';
import 'package:harcapp_core/chords/model/chord.dart';
import 'package:harcapp_core/chords/model/instrument.dart';
import 'package:harcapp_core/chords/widgets/chord_tile.dart';
import 'package:harcapp_core/chords/widgets/instrument_button.dart';
import 'package:harcapp_core/song_book/providers.dart';
import 'package:harcapp_core/song_book/settings.dart';
import 'package:harcapp_core/song_book/song_book_chords.dart';
import 'package:oktoast/oktoast.dart';
import 'package:provider/provider.dart';

Widget app(Widget child) => OKToast(
  child: MaterialApp(
    theme: ThemeData(
      cardTheme: const CardThemeData(color: Colors.white),
      hintColor: Colors.grey,
      textTheme: const TextTheme(bodySmall: TextStyle(color: Colors.black)),
    ),
    home: Scaffold(body: SingleChildScrollView(child: child)),
  ),
);

/// Only the instrument is read; the rest of the settings are never touched.
class _Settings extends SongBookSettTempl {
  @override
  InstrumentType chordsDrawType = InstrumentType.GUITAR;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('a chord tile plays on tap and on hold', (tester) async {
    final engine = FakeAudioEngine();
    final played = <String>[];
    await tester.pumpWidget(
      app(
        ChordTile(
          chord: GChord.chordDrawableMap['C']!.first,
          instrument: InstrumentType.GUITAR,
          sound: ChordSound(SamplePlayer(engine)),
          onPlay: (style) => played.add(style.name),
        ),
      ),
    );
    await tester.tap(find.byType(ChordTile));
    await tester.pump();
    // C is x32010: five strings sound.
    expect(engine.started, hasLength(5));
    await tester.longPress(find.byType(ChordTile));
    await tester.pump(const Duration(seconds: 1));
    expect(played, ['down', 'arpeggio']);
    expect(engine.started, hasLength(10));
    // Let the hint toast run out.
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('a chord tile tells when the chord cannot sound', (
    tester,
  ) async {
    final engine = FakeAudioEngine()..loadError = 'no audio';
    final errors = <String>[];
    await tester.pumpWidget(
      app(
        ChordTile(
          chord: GChord.chordDrawableMap['C']!.first,
          instrument: InstrumentType.GUITAR,
          sound: ChordSound(SamplePlayer(engine)),
          tapHint: (_) {},
          onError: (_, reason) => errors.add(reason),
        ),
      ),
    );
    await tester.tap(find.byType(ChordTile));
    await tester.pump();
    expect(errors, [contains('no audio')]);
  });

  testWidgets('the instrument button moves to the next instrument', (
    tester,
  ) async {
    var instrument = InstrumentType.MANDOLIN;
    await tester.pumpWidget(
      app(
        StatefulBuilder(
          builder:
              (context, setState) => InstrumentButton(
                value: instrument,
                onChanged: (value) => setState(() => instrument = value),
              ),
        ),
      ),
    );
    expect(find.text('MANDO'), findsOneWidget);
    await tester.tap(find.byType(InstrumentButton));
    await tester.pump();
    expect(instrument, InstrumentType.GUITAR);
    expect(find.text('GITARA'), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('the song book instrument button changes its setting', (
    tester,
  ) async {
    final settings = _Settings();
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => ChordsDrawTypeProvider(settings),
        child: app(const SongBookInstrumentButton()),
      ),
    );
    expect(find.text('GITARA'), findsOneWidget);

    await tester.tap(find.byType(InstrumentButton));
    await tester.pump();
    expect(settings.chordsDrawType, InstrumentType.UKULELE);
    expect(find.text('UKULELE'), findsOneWidget);

    await tester.tap(find.byType(InstrumentButton));
    await tester.pump();
    await tester.tap(find.byType(InstrumentButton));
    await tester.pump();
    expect(settings.chordsDrawType, InstrumentType.GUITAR);

    await tester.pump(const Duration(seconds: 10));
  });
}

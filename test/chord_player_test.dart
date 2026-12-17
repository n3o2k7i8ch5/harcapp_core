import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/audio/fake_audio_engine.dart';
import 'package:harcapp_core/audio/sample_player.dart';
import 'package:harcapp_core/chords/audio/chord_sound.dart';
import 'package:harcapp_core/chords/model/chord_lookup.dart';
import 'package:harcapp_core/chords/model/chord_voicing.dart';
import 'package:harcapp_core/chords/model/instrument.dart';
import 'package:harcapp_core/chords/widgets/chord_player/chord_player_dialog.dart';
import 'package:harcapp_core/chords/widgets/playable_fretboard.dart';
import 'package:harcapp_core/comm_classes/sha_pref.dart';
import 'package:harcapp_core/song_book/providers.dart';
import 'package:harcapp_core/song_book/settings.dart';
import 'package:harcapp_core/song_book/song_book_chords.dart';
import 'package:harcapp_core/song_book/song_editor/song_draft.dart';
import 'package:harcapp_core/song_book/widgets/song_text_and_chords_widget.dart';
import 'package:oktoast/oktoast.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Only the instrument is read; the rest of the settings are never touched.
class _Settings extends SongBookSettingsTemplate {
  @override
  InstrumentType chordsDrawType = InstrumentType.GUITAR;

  @override
  bool chordsTrailing = true;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

SongDraft _song() {
  final song = SongDraft.empty();
  song.hasRefren = false;
  song.songParts.add(
    SongPart.empty()
      ..setText('Pierwsza linijka\nDruga linijka')
      ..chords = 'C G\na F',
  );
  return song;
}

/// Lets the card grow or shrink: the first frame only starts the animation.
Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await ShaPref.init();
  });

  /// Opens the player from a button. By default the song book's, with
  /// [song]; with [sound] the plain player, playing on it.
  Future<void> open(
    WidgetTester tester,
    SongDraft song,
    Size screen, {
    bool chordsTrailing = true,
    ChordSound? sound,
  }) async {
    final settings = _Settings()..chordsTrailing = chordsTrailing;
    tester.view.physicalSize = screen;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(
            create: (_) => ChordsDrawTypeProvider(settings),
          ),
          ChangeNotifierProvider(
            create: (_) => ChordsTrailingProvider(settings),
          ),
        ],
        child: OKToast(
          child: MaterialApp(
            theme: ThemeData(
              cardTheme: const CardThemeData(color: Colors.white),
              hintColor: Colors.grey,
              textTheme: const TextTheme(
                bodySmall: TextStyle(color: Colors.black),
              ),
            ),
            home: Builder(
              builder:
                  (context) => TextButton(
                    onPressed:
                        () =>
                            sound == null
                                ? showSongBookChordPlayer(
                                  context,
                                  ['C', 'G', 'a', 'F'],
                                  selected: 'G',
                                  song: song.preview,
                                )
                                : showChordPlayer(
                                  context,
                                  ['C', 'G', 'a', 'F'],
                                  instrument: InstrumentType.GUITAR,
                                  sound: sound,
                                ),
                    child: const Text('open'),
                  ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  const show = 'Pokaż tekst i chwyty';

  testWidgets('the player shows the words and chords of the song on demand', (
    tester,
  ) async {
    final song = _song();
    // The test font is wide and wraps the player; a tall screen leaves room.
    await open(tester, song, const Size(800, 1800));

    expect(find.text(show), findsOneWidget);
    expect(find.byType(SongTextAndChordsWidget), findsNothing);

    await tester.tap(find.text(show));
    await _settle(tester);
    expect(tester.takeException(), isNull);
    expect(find.byType(SongTextAndChordsWidget), findsOneWidget);
    expect(find.text('Pierwsza linijka'), findsOneWidget);
    expect(find.text('Druga linijka'), findsOneWidget);
    expect(find.text('C G'), findsOneWidget);
    expect(find.text('a F'), findsOneWidget);
    expect(find.text(show), findsNothing);

    // The words on the left, the chords on the right, as in the song book.
    expect(
      tester.getRect(find.text('Pierwsza linijka')).right,
      lessThanOrEqualTo(tester.getRect(find.text('C G')).left),
    );
    // Each line has its chords beside it; every other line is on gray.
    expect(
      tester.getCenter(find.text('Druga linijka')).dy,
      tester.getCenter(find.text('a F')).dy,
    );
    final rows = tester.widget<Table>(find.byType(Table)).children;
    expect([
      for (final row in rows) (row.decoration as BoxDecoration?)?.color != null,
    ], [false, true]);

    await tester.tap(find.text('Ukryj'));
    await _settle(tester);
    expect(find.byType(SongTextAndChordsWidget), findsNothing);
    expect(find.text(show), findsOneWidget);

    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('a long song scrolls inside the card, within the screen', (
    tester,
  ) async {
    final song = SongDraft.empty()..hasRefren = false;
    for (int i = 0; i < 6; i++)
      song.songParts.add(
        SongPart.empty()
          ..setText(List.filled(12, 'linijka').join('\n'))
          ..chords = List.filled(12, 'C').join('\n'),
      );
    const screen = Size(800, 1000);
    await open(tester, song, screen);

    await tester.tap(find.text(show));
    await _settle(tester);
    expect(tester.takeException(), isNull);

    final songText = find.byType(SongTextAndChordsWidget);
    final card = tester.getRect(songText);
    expect(card.bottom, lessThanOrEqualTo(screen.height));
    expect(find.byType(SingleChildScrollView), findsWidgets);

    // The way to hide it is at the end of the text, out of sight until then.
    expect(tester.getRect(find.text('Ukryj')).bottom, greaterThan(card.bottom));
    await tester.drag(songText, const Offset(0, -5000));
    await _settle(tester);
    expect(
      tester.getRect(find.text('Ukryj')).bottom,
      lessThanOrEqualTo(tester.getRect(songText).bottom),
    );

    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('the tempo sits in a menu opened from the bar', (tester) async {
    await open(tester, _song(), const Size(800, 1800));

    double shown() =>
        tester
            .widget<AnimatedOpacity>(find.byKey(const ValueKey('tempoMenu')))
            .opacity;

    // Closed at first: only the icon on top.
    expect(shown(), 0);
    final iconTop = tester.getTopLeft(find.byTooltip('Tempo'));
    final boardTop = tester.getTopLeft(find.byType(PlayableFretboard));

    await tester.tap(find.byTooltip('Tempo'));
    await _settle(tester);
    expect(shown(), 1);
    expect(find.text('75 BPM'), findsOneWidget);

    // It opens right under the button, over the fretboard.
    final slider = tester.getRect(find.byType(Slider));
    expect(
      slider.top,
      greaterThanOrEqualTo(tester.getRect(find.byTooltip('Tempo')).bottom),
    );

    // Neither the bar nor the fretboard moved.
    expect(tester.getTopLeft(find.byTooltip('Tempo')), iconTop);
    expect(tester.getTopLeft(find.byType(PlayableFretboard)), boardTop);

    // A change of the tempo keeps the menu open.
    await tester.drag(find.byType(Slider), const Offset(100, 0));
    await tester.pump(const Duration(seconds: 3));
    expect(shown(), 1);
    expect(find.text('75 BPM'), findsNothing);

    // Left alone, it closes by itself.
    await tester.pump(const Duration(seconds: 5));
    await _settle(tester);
    expect(shown(), 0);

    // The icon opens it again and closes it; it fades, it does not vanish.
    await tester.tap(find.byTooltip('Tempo'));
    await _settle(tester);
    expect(shown(), 1);
    await tester.tap(find.byTooltip('Tempo'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 90));
    final opacity = shown();
    expect(opacity, 0); // the target
    final faded =
        tester
            .renderObject<RenderAnimatedOpacity>(
              find.byKey(const ValueKey('tempoMenu')),
            )
            .opacity
            .value;
    expect(faded, inExclusiveRange(0, 1));
    await _settle(tester);

    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('a progression cut off by the fretboard stays on its chord', (
    tester,
  ) async {
    final sound = ChordSound(SamplePlayer(FakeAudioEngine()));
    await open(tester, _song(), const Size(800, 1800), sound: sound);
    final lit = <String>[];
    final listening = sound.hits.listen((h) => lit.add('${h.string}'));

    await tester.tap(find.byTooltip('Odtwarzaj'));
    await tester.pump();
    // The default tempo is 75: a chord lasts 1.6 s. Into the second one.
    await tester.pump(const Duration(milliseconds: 2000));
    final g = ChordVoicing.fromChord(
      chordVariants('G', InstrumentType.GUITAR).first,
      InstrumentType.GUITAR,
    );
    PlayableFretboard board() =>
        tester.widget<PlayableFretboard>(find.byType(PlayableFretboard));
    expect(
      ChordVoicing.fromChord(board().variants.first, InstrumentType.GUITAR),
      g,
    );
    expect(lit, isNotEmpty);

    // A tap on the board strums the chord it shows: the progression stops
    // there, not back at the first chord.
    await tester.tap(find.byType(PlayableFretboard));
    await tester.pump();
    await tester.pump();
    expect(find.byTooltip('Odtwarzaj'), findsOneWidget);
    expect(
      ChordVoicing.fromChord(board().variants.first, InstrumentType.GUITAR),
      g,
    );

    // A tile of the strip shows its chord and plays it, the same way.
    await tester.tap(find.text('F').last);
    await tester.pump();
    expect(board().variants.first.name, 'F');

    listening.cancel();
    sound.stop();
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('the arrows strum the chord shown and move between chords', (
    tester,
  ) async {
    final sound = ChordSound(SamplePlayer(FakeAudioEngine()));
    await open(tester, _song(), const Size(800, 1800), sound: sound);
    final hit = <int>[];
    final listening = sound.hits.listen((h) => hit.add(h.string));
    String shown() =>
        tester.widget<PlayableFretboard>(find.byType(PlayableFretboard)).variants.first.name;

    expect(shown(), 'C');
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(shown(), 'G');
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump();
    expect(shown(), 'C');
    // Not before the first one.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump();
    expect(shown(), 'C');

    // Across the strings as drawn, the bass at the bottom: down from the
    // treble, up from the bass.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump(const Duration(seconds: 1));
    expect(hit, isNotEmpty);
    expect(hit, [...hit]..sort((a, b) => b - a));
    hit.clear();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pump(const Duration(seconds: 1));
    expect(hit, isNotEmpty);
    expect(hit, [...hit]..sort());

    listening.cancel();
    sound.stop();
    await tester.pump(const Duration(seconds: 10));
  });
}

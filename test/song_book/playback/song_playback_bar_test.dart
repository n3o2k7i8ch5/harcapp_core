import 'package:flutter/material.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/comm_classes/color_pack.dart';
import 'package:harcapp_core/comm_widgets/app_button.dart';
import 'package:harcapp_core/song_book/playback/playback_controller.dart';
import 'package:harcapp_core/song_book/playback/playback_session.dart';
import 'package:harcapp_core/song_book/playback/playback_source.dart';
import 'package:harcapp_core/song_book/playback/song_audio.dart';
import 'package:harcapp_core/song_book/playback/widgets/song_playback_bar.dart';
import 'package:harcapp_core/song_book/song_header.dart';

import 'test_settings.dart';

class FakeSession extends PlaybackSession {
  FakeSession(super.source);
  @override
  Future<void> start() async {
    setPhase(PlaybackPhase.ready);
    setPlaying(true);
    setDuration(const Duration(minutes: 2));
  }

  @override
  Future<void> playImpl() async => setPlaying(true);
  @override
  Future<void> pauseImpl() async => setPlaying(false);
  @override
  Future<void> seekImpl(Duration position) async {}
}

SongHeader song(String id, {String? yt}) =>
    SongHeader(id: id, title: id, youtubeVideoId: yt);

Widget wrap(Widget sliver) => Builder(
  builder:
      (context) => MaterialApp(
        theme: const ColorPackSimple().themeData(context),
        home: Scaffold(body: CustomScrollView(slivers: [sliver])),
      ),
);

void main() {
  final ctrl = SongbookPlaybackController.instance;

  setUp(() {
    ctrl.settings = TestSettings();
    AudioMeta.set({
      'o!_x': const [SongAudio('x.mp3', performer: 'Ktoś')],
    });
    ctrl.sessionFactory = (source) => FakeSession(source);
  });

  tearDown(() async {
    await ctrl.stop();
    ctrl.sessionFactory = null;
    AudioMeta.reset();
  });

  testWidgets(
    'podgląd: ikona rodzaju, nazwa, „otwórz” — bez ▶ i bez sterowania',
    (tester) async {
      await tester.pumpWidget(
        wrap(
          SongPlaybackBar(
            song('o!_x', yt: 'abc'),
            settings: TestSettings(),
            mode: PlaybackBarMode.preview,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Pierwszy kafelek to nagranie mp3 (mp3 przed filmem).
      expect(find.text('Ktoś'), findsOneWidget);
      expect(find.byIcon(MdiIcons.musicNote), findsOneWidget);
      expect(find.byIcon(MdiIcons.openInNew), findsOneWidget);
      expect(find.byIcon(MdiIcons.play), findsNothing);
      expect(find.byIcon(MdiIcons.repeatOff), findsNothing);
      expect(find.byIcon(MdiIcons.shuffleDisabled), findsNothing);
    },
  );

  testWidgets('podgląd nie przykleja się, choćby coś z tej piosenki grało', (
    tester,
  ) async {
    final s = song('o!_x', yt: 'abc');
    await ctrl.play(PlaybackSource.youtube(s));
    expect(
      SongPlaybackBar.isSticky(s, TestSettings()),
      isTrue,
      reason: 'w trybie interaktywnym by się przykleił',
    );

    await tester.pumpWidget(
      wrap(
        SongPlaybackBar(
          s,
          settings: TestSettings(),
          mode: PlaybackBarMode.preview,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final header = tester.widget<SliverPersistentHeader>(
      find.byType(SliverPersistentHeader),
    );
    expect(header.pinned, isFalse);
  });

  testWidgets('interaktywny: ▶, a po starcie pauza i strzałki przewijania', (
    tester,
  ) async {
    final s = song('o!_x', yt: 'abc');
    await tester.pumpWidget(wrap(SongPlaybackBar(s, settings: TestSettings())));
    await tester.pumpAndSettle();

    expect(find.byIcon(MdiIcons.play), findsOneWidget);
    expect(find.byIcon(MdiIcons.repeatOff), findsOneWidget);
    expect(find.byIcon(MdiIcons.shuffleDisabled), findsOneWidget);
    // Strzałki są w drzewie, ale zwinięte do zera i wygaszone — dopóki nic
    // nie gra, nie ma czego przewijać.
    final rewindBefore = tester.widget<AnimatedOpacity>(
      find
          .ancestor(
            of: find.byIcon(MdiIcons.rewind),
            matching: find.byType(AnimatedOpacity),
          )
          .first,
    );
    expect(rewindBefore.opacity, 0);

    // Start z kontrolera (jak z ikony w rzędzie przycisków albo autoodtwarzania).
    await ctrl.play(preferredPlaybackSourceOf(s)!);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byIcon(MdiIcons.pause), findsOneWidget);
    final rewindAfter = tester.widget<AnimatedOpacity>(
      find
          .ancestor(
            of: find.byIcon(MdiIcons.rewind),
            matching: find.byType(AnimatedOpacity),
          )
          .first,
    );
    expect(rewindAfter.opacity, 1);

    // Przyklejony, bo ustawienie na tak i piosenka jest zaangażowana.
    final header = tester.widget<SliverPersistentHeader>(
      find.byType(SliverPersistentHeader),
    );
    expect(header.pinned, isTrue);
  });

  testWidgets('ustawienie „nie przyklejaj” wygrywa z graniem', (tester) async {
    final s = song('o!_x', yt: 'abc');
    final settings = TestSettings()..stickyPlaybackBar = false;
    await ctrl.play(preferredPlaybackSourceOf(s)!);

    await tester.pumpWidget(wrap(SongPlaybackBar(s, settings: settings)));
    await tester.pumpAndSettle();

    expect(SongPlaybackBar.stickyExtent(s, 400, settings), 0);
    final header = tester.widget<SliverPersistentHeader>(
      find.byType(SliverPersistentHeader),
    );
    expect(header.pinned, isFalse);
  });

  group('co po nagraniu:', () {
    test('każdy tryb ma własne zdanie; losowanie zmienia tylko „następną”', () {
      expect(
        autoplayModeText(AutoplayMode.one, random: false),
        'Po nagraniu: koniec',
      );
      expect(
        autoplayModeText(AutoplayMode.one, random: true),
        'Po nagraniu: koniec',
      );

      expect(
        autoplayModeText(AutoplayMode.next, random: false),
        'Po nagraniu: następna piosenka',
      );
      expect(
        autoplayModeText(AutoplayMode.next, random: true),
        'Po nagraniu: losowa piosenka',
      );

      expect(
        autoplayModeText(AutoplayMode.repeat, random: false),
        'Po nagraniu: to samo od nowa',
      );
      expect(
        autoplayModeText(AutoplayMode.repeat, random: true),
        'Po nagraniu: to samo od nowa',
      );
    });

    testWidgets('losowanie klikalne tylko przy „następnej”', (WidgetTester tester) async {
      final SongHeader s = song('o!_x', yt: 'abc');
      SongbookPlaybackController.instance.autoplayMode = AutoplayMode.one;
      await tester.pumpWidget(
        wrap(SongPlaybackBar(s, settings: TestSettings())),
      );
      await tester.pumpAndSettle();

      AppButton shuffleButton() => tester.widget<AppButton>(
        find
            .ancestor(
              of: find.byIcon(MdiIcons.shuffleDisabled),
              matching: find.byType(AppButton),
            )
            .first,
      );

      expect(
        shuffleButton().onTap,
        isNull,
        reason: 'wyszarzony ma być też martwy',
      );

      SongbookPlaybackController.instance.autoplayMode = AutoplayMode.repeat;
      await tester.pump();
      expect(shuffleButton().onTap, isNull);

      SongbookPlaybackController.instance.autoplayMode = AutoplayMode.next;
      await tester.pump();
      expect(shuffleButton().onTap, isNotNull);
    });
  });

  testWidgets('podmiana piosenki na tym samym pasku przelicza kafelki', (
    WidgetTester tester,
  ) async {
    final SongHeader s = song('o!_x', yt: 'abc');
    await tester.pumpWidget(
      wrap(SongPlaybackBar(s, settings: TestSettings())),
    );
    await tester.pumpAndSettle();
    expect(find.text('Ktoś'), findsOneWidget);

    // Ponowne zbudowanie z tą samą piosenką zostawia jej kafelki.
    await tester.pumpWidget(
      wrap(SongPlaybackBar(s, settings: TestSettings())),
    );
    expect(find.text('Ktoś'), findsOneWidget);

    // Podmiana piosenki przelicza kafelki (`didUpdateWidget`).
    await tester.pumpWidget(
      wrap(SongPlaybackBar(song('o!_y', yt: 'xyz'), settings: TestSettings())),
    );
    expect(find.text('Ktoś'), findsNothing);
    expect(find.text('YouTube'), findsOneWidget);
  });

  test('heightFor: dwa rzędy, gdy przyciski nie mieszczą się obok nazwy', () {
    final s = song('o!_x', yt: 'abc');
    // Szeroko — jeden rząd; wąsko — nazwa i przyciski nie zmieszczą się.
    expect(SongPlaybackBar.heightFor(s, 600), SongPlaybackBar.rowHeight);
    expect(SongPlaybackBar.heightFor(s, 120), 2 * SongPlaybackBar.rowHeight);
  });
}

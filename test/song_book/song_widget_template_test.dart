import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/chords/model/instrument.dart';
import 'package:harcapp_core/song_book/playback/autoplay_mode.dart';
import 'package:harcapp_core/song_book/providers.dart';
import 'package:harcapp_core/song_book/settings.dart';
import 'package:harcapp_core/song_book/song.dart';
import 'package:harcapp_core/song_book/song_book.dart';
import 'package:harcapp_core/song_book/widgets/song_widget_template.dart';

class _Settings extends SongBookSettingsTemplate{
  @override bool alwaysOnScreen = false;
  @override bool scrollText = false;
  @override double autoscrollTextSpeed = 0.1;
  @override bool showChords = true;
  @override bool chordsTrailing = false;
  @override bool chordsDrawShow = false;
  @override InstrumentType chordsDrawType = InstrumentType.GUITAR;
  @override AutoplayMode autoplayMode = AutoplayMode.one;
  @override bool autoplayRandom = false;
}

DisplayedSong _song(String text) => DisplayedSong(Song.fromMap('own_1', {
  'title': 'Piosenka',
  'parts': [{'text': text, 'chords': 'a', 'shift': false}],
}));

void main(){

  final _Settings settings = _Settings();

  Future<void> pump(WidgetTester tester, DisplayedSong song) => tester.pumpWidget(HarcAppSongBook(
    MaterialApp(home: Material(child: SongWidgetTemplate(
      song,
      settings,
      scrollController: ScrollController(),
    ))),
    settings,
  ));

  double fontSize(WidgetTester tester) =>
      tester.state<SongWidgetTemplateState>(find.byType(SongWidgetTemplate)).textSizeProvider.value;

  testWidgets('nowa wersja tej samej piosenki: rozmiar tekstu liczony od nowa', (tester) async {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await pump(tester, _song('Krótki wers'));
    await tester.pumpAndSettle();
    tester.takeException();
    final double short = fontSize(tester);

    // Ten sam widżet, nowa piosenka z wersem, który się nie zmieści.
    await pump(tester, _song('Bardzo długi wers piosenki, który na wąskim ekranie musi zmniejszyć czcionkę'));
    await tester.pumpAndSettle();
    tester.takeException();
    expect(fontSize(tester), lessThan(short));

    await pump(tester, _song('Krótki wers'));
    await tester.pumpAndSettle();
    tester.takeException();
    expect(fontSize(tester), short);
  });

}

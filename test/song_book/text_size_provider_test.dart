import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/song_book/providers.dart';
import 'package:harcapp_core/values/dimen.dart';
import 'package:harcapp_core/song_book/displayed_song.dart';
import 'package:harcapp_core/song_book/song.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const text =
      'To jest bardzo dluga linia tekstu piosenki bez zadnego zlamania';
  const chords = 'a d e a d e a d e';
  const nums = '1';

  test(
    'songTextStyle zeruje letterSpacing, zeby motyw M3 nie rozjechal chwytow',
    () {
      final style = TextSizeProvider.songTextStyle(18);
      expect(style.letterSpacing, 0);
      expect(style.wordSpacing, 0);
      expect(style.fontFamily, TextSizeProvider.songFontFamily);
      expect(style.height, TextSizeProvider.songLineHeight);
    },
  );

  test('fits nie zmniejsza czcionki, gdy linia sie miesci', () {
    final scale = TextSizeProvider.fits(
      2000,
      TextScaler.noScaling,
      text,
      chords,
      nums,
      TextSizeProvider.defFontSize,
    );
    expect(scale, 1);
  });

  test('fits zmniejsza czcionke, gdy linia musialaby sie zlamac', () {
    const fontSize = TextSizeProvider.defFontSize;
    final scale = TextSizeProvider.fits(
      80,
      TextScaler.noScaling,
      text,
      chords,
      nums,
      fontSize,
    );
    expect(scale, lessThan(1));
    expect(scale * fontSize, greaterThanOrEqualTo(Dimen.textSizeLimit));

    final atFitted = TextSizeProvider.fits(
      80,
      TextScaler.noScaling,
      text,
      chords,
      nums,
      scale * fontSize,
    );
    expect(atFitted, 1);
  });

  group('rozmiar wybrany przyciskami', () {
    DisplayedSong song(String text, {String chords = 'a'}) => DisplayedSong(Song.fromMap('own_1', {
      'title': 'Piosenka',
      'parts': [{'text': text, 'chords': chords, 'shift': false}],
    }));

    test('przelicza od wybranego, nie od przeliczonego po drodze', () {
      final prov = TextSizeProvider(TextScaler.noScaling);
      final DisplayedSong short = song('Krótki');
      prov.tryInit(short, 300, chordsVisible: true);
      expect(prov.value, TextSizeProvider.defFontSize);
      prov.up(short, chordsVisible: true);
      final double wanted = prov.value;
      expect(wanted, greaterThan(TextSizeProvider.defFontSize));

      // Szersze chwyty zmniejszają czcionkę, ale wybrany rozmiar zostaje.
      prov.recalculate(song('Krótki', chords: chords), chordsVisible: true);
      expect(prov.value, lessThan(wanted));
      prov.recalculate(short, chordsVisible: true);
      expect(prov.value, wanted);
    });

    test('forgetSizes: następne tryInit liczy od nowa', () {
      final prov = TextSizeProvider(TextScaler.noScaling);
      prov.tryInit(song('Krótki'), 300, chordsVisible: true);
      final double short = prov.value;
      prov.tryInit(song(text), 300, chordsVisible: true);
      expect(prov.value, short); // z pamięci podręcznej (rozmiar nie przeliczony)
      prov.forgetSizes();
      prov.tryInit(song(text), 300, chordsVisible: true);
      expect(prov.value, lessThan(short));
    });
  });
}

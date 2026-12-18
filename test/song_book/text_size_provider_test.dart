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
  group('setSize (szczypanie)', () {
    DisplayedSong song(String text) => DisplayedSong(Song.fromMap('own_1', {
      'title': 'Piosenka',
      'parts': [{'text': text, 'chords': 'a', 'shift': false}],
    }));

    // Czcionka testowa ma kwadratowe litery: długa linia mieści się
    // w granicach rozmiaru dopiero na takiej szerokości.
    TextSizeProvider init(DisplayedSong s) =>
        TextSizeProvider(TextScaler.noScaling)..tryInit(s, 900, chordsVisible: true);

    test('zaokrągla do kroku, w granicach', () {
      final DisplayedSong short = song('Krótki');
      final prov = init(short);
      expect(prov.setSize(19.2, short, chordsVisible: true), isTrue);
      expect(prov.value, 19.0);
      prov.setSize(19.3, short, chordsVisible: true);
      expect(prov.value, 19.5);
      prov.setSize(100, short, chordsVisible: true);
      expect(prov.value, TextSizeProvider.maxFontSize);
      prov.setSize(1, short, chordsVisible: true);
      expect(prov.value, Dimen.textSizeLimit);
    });

    test('długa linia: nie większy, niż mieści się na szerokość', () {
      final DisplayedSong long = song(text);
      final prov = init(long);
      final double fitted = prov.value;
      expect(fitted, inExclusiveRange(Dimen.textSizeLimit + 1, TextSizeProvider.defFontSize));
      expect(prov.setSize(TextSizeProvider.maxFontSize, long, chordsVisible: true), isFalse);
      expect(prov.value, fitted);
      prov.down();
      prov.down();
      expect(prov.setSize(TextSizeProvider.maxFontSize, long, chordsVisible: true), isTrue);
      expect(prov.value, fitted);
    });

    test('powiększanie z rozmiaru spoza kroku nie zmniejsza', () {
      final DisplayedSong long = song(text);
      final prov = init(long);
      final double current = prov.value + 0.2;
      prov.value = current;
      expect(prov.setSize(current + TextSizeProvider.fontSizeStep, long, chordsVisible: true), isFalse);
      expect(prov.value, current);
    });

    test('rozmiar ze szczypania przeżywa przeliczenie (np. po transpozycji)', () {
      final DisplayedSong short = song('Krótki');
      final prov = init(short);
      prov.setSize(20, short, chordsVisible: true);
      expect(prov.recalculate(short, chordsVisible: true), 20);
      expect(prov.value, 20);
    });

    test('currentValue: null przed tryInit i po forgetSizes', () {
      final DisplayedSong short = song('Krótki');
      final prov = TextSizeProvider(TextScaler.noScaling);
      expect(prov.currentValue, isNull);
      prov.tryInit(short, 900, chordsVisible: true);
      expect(prov.currentValue, prov.value);
      prov.forgetSizes();
      expect(prov.currentValue, isNull);
    });

    test('preview: jak setSize, bez zmiany i powiadomień; commit co klatkę tego samego gestu', () {
      final DisplayedSong long = song(text);
      final prov = init(long);
      final double fitted = prov.value;
      prov.down();
      prov.down();
      expect(TextSizeProvider(TextScaler.noScaling).preview(long, chordsVisible: true), isNull);
      int notified = 0;
      prov.addListener(() => notified++);
      final preview = prov.preview(long, chordsVisible: true)!;
      expect(preview.sizeFor(TextSizeProvider.maxFontSize), fitted);
      expect(preview.sizeFor(fitted - 0.2), fitted);
      expect(preview.sizeFor(1), Dimen.textSizeLimit);
      expect((prov.value, notified), (fitted - 2*TextSizeProvider.fontSizeStep, 0));
      expect(preview.commit(TextSizeProvider.maxFontSize), isTrue);
      expect((prov.value, notified), (fitted, 1));
      expect(preview.commit(TextSizeProvider.maxFontSize), isFalse);
      expect(notified, 1);
      // Kolejne klatki gestu: w dół i z powrotem, od rozmiaru ze startu.
      expect(preview.commit(fitted - 3*TextSizeProvider.fontSizeStep), isTrue);
      expect((prov.value, notified), (fitted - 3*TextSizeProvider.fontSizeStep, 2));
      expect(preview.commit(TextSizeProvider.maxFontSize), isTrue);
      expect((prov.value, notified), (fitted, 3));
      // Rozmiar zmieniony z zewnątrz — liczy od niego.
      prov.down();
      expect(preview.commit(fitted - TextSizeProvider.fontSizeStep), isFalse);
      expect(preview.commit(TextSizeProvider.maxFontSize), isTrue);
      expect(prov.value, fitted);
    });

    test('bez zmiany — bez powiadomienia; przed tryInit — nic', () {
      final DisplayedSong short = song('Krótki');
      expect(TextSizeProvider(TextScaler.noScaling).setSize(20, short, chordsVisible: true), isFalse);
      final prov = init(short);
      int notified = 0;
      prov.addListener(() => notified++);
      expect(prov.setSize(prov.value + 0.1, short, chordsVisible: true), isFalse);
      expect(notified, 0);
      prov.setSize(prov.value + 1, short, chordsVisible: true);
      expect(notified, 1);
    });
  });
}

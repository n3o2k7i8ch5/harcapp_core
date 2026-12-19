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

  DisplayedSong song(String text, {String chords = 'a'}) => DisplayedSong(Song.fromMap('own_1', {
    'title': 'Piosenka',
    'parts': [{'text': text, 'chords': chords, 'shift': false}],
  }));

  group('rozmiar wybrany przyciskami', () {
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

    test('currentValue: null przed tryInit i po forgetSizes', () {
      final prov = TextSizeProvider(TextScaler.noScaling);
      expect(prov.currentValue, isNull);
      prov.tryInit(song('Krótki'), 900, chordsVisible: true);
      expect(prov.currentValue, prov.value);
      prov.forgetSizes();
      expect(prov.currentValue, isNull);
    });
  });

  group('TextSizeSession (szczypanie)', () {
    // Czcionka testowa ma kwadratowe litery: długa linia mieści się
    // w granicach rozmiaru dopiero na takiej szerokości.
    TextSizeProvider init(DisplayedSong s) =>
        TextSizeProvider(TextScaler.noScaling)..tryInit(s, 900, chordsVisible: true);

    TextSizeSession session(TextSizeProvider prov, DisplayedSong s) =>
        prov.startResize(s, chordsVisible: true)!;

    test('przed tryInit — bez sesji', () {
      expect(TextSizeProvider(TextScaler.noScaling).startResize(song('Krótki'), chordsVisible: true), isNull);
    });

    test('zaokrągla do kroku, w granicach', () {
      final DisplayedSong short = song('Krótki');
      final prov = init(short);
      final resize = session(prov, short);
      expect(resize.set(19.2), isTrue);
      expect(prov.value, 19.0);
      resize.set(19.3);
      expect(prov.value, 19.5);
      resize.set(100);
      expect(prov.value, TextSizeProvider.maxFontSize);
      resize.set(1);
      expect(prov.value, Dimen.textSizeLimit);
    });

    test('długa linia: nie większy, niż mieści się na szerokość', () {
      final DisplayedSong long = song(text);
      final prov = init(long);
      final double fitted = prov.value;
      expect(fitted, inExclusiveRange(Dimen.textSizeLimit + 1, TextSizeProvider.defFontSize));
      expect(session(prov, long).set(TextSizeProvider.maxFontSize), isFalse);
      expect(prov.value, fitted);
      prov.down();
      prov.down();
      expect(session(prov, long).set(TextSizeProvider.maxFontSize), isTrue);
      expect(prov.value, fitted);
    });

    test('powiększanie z rozmiaru spoza kroku nie zmniejsza', () {
      final DisplayedSong long = song(text);
      final prov = init(long);
      final double current = prov.value + 0.2;
      prov.value = current;
      expect(session(prov, long).set(current + TextSizeProvider.fontSizeStep), isFalse);
      expect(prov.value, current);
    });

    test('rozmiar ze szczypania przeżywa przeliczenie (np. po transpozycji)', () {
      final DisplayedSong short = song('Krótki');
      final prov = init(short);
      session(prov, short).set(20);
      expect(prov.recalculate(short, chordsVisible: true), 20);
      expect(prov.value, 20);
    });

    test('bez zmiany — bez powiadomienia', () {
      final DisplayedSong short = song('Krótki');
      final prov = init(short);
      final resize = session(prov, short);
      int notified = 0;
      prov.addListener(() => notified++);
      expect(resize.set(prov.value + 0.1), isFalse);
      expect(notified, 0);
      expect(resize.changed, isFalse);
      resize.set(prov.value + 1);
      expect(notified, 1);
      expect(resize.changed, isTrue);
    });

    test('co klatkę tego samego gestu: w dół i z powrotem, od rozmiaru ze startu', () {
      final DisplayedSong long = song(text);
      final prov = init(long);
      final double fitted = prov.value;
      const double step = TextSizeProvider.fontSizeStep;
      prov.down();
      prov.down();
      int notified = 0;
      prov.addListener(() => notified++);
      final resize = session(prov, long);
      expect(resize.start, fitted - 2*step);
      expect(resize.set(TextSizeProvider.maxFontSize), isTrue);
      expect((prov.value, notified), (fitted, 1));
      expect(resize.set(TextSizeProvider.maxFontSize), isFalse);
      expect(notified, 1);
      expect(resize.set(fitted - 3*step), isTrue);
      expect((prov.value, notified), (fitted - 3*step, 2));
      expect(resize.set(TextSizeProvider.maxFontSize), isTrue);
      expect((prov.value, notified), (fitted, 3));
    });

    test('zmiana z zewnątrz (np. −): kolejne klatki liczą od niej', () {
      final DisplayedSong long = song(text);
      final prov = init(long);
      final double fitted = prov.value;
      const double step = TextSizeProvider.fontSizeStep;
      final resize = session(prov, long);
      expect(resize.set(fitted - step), isTrue);

      prov.down();
      expect(prov.value, fitted - 2*step);
      // Ten sam rozmiar co z zewnątrz — bez zmiany; potem w górę do dopasowanego.
      expect(resize.set(fitted - 2*step), isFalse);
      expect(resize.set(TextSizeProvider.maxFontSize), isTrue);
      expect(prov.value, fitted);
      expect(resize.set(fitted - step), isTrue);
      expect(resize.set(TextSizeProvider.maxFontSize), isTrue);
      expect(prov.value, fitted);

      // Z zewnątrz ponad dopasowany: w górę nie mniej niż on, także po
      // zmniejszeniu w tym samym geście.
      prov.value = fitted + 1;
      expect(resize.set(TextSizeProvider.maxFontSize), isFalse);
      expect(resize.set(fitted), isTrue);
      expect(resize.set(TextSizeProvider.maxFontSize), isTrue);
      expect(prov.value, fitted + 1);
      expect(resize.changed, isTrue);
    });
  });
}

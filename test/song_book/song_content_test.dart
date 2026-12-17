import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/comm_widgets/chord_shifter.dart';
import 'package:harcapp_core/song_book/song.dart';
import 'package:harcapp_core/song_book/song_editor/song_raw.dart';
import 'package:harcapp_core/song_book/song_element.dart';
import 'package:harcapp_core/song_book/song_map_keys.dart';
import 'package:harcapp_core/song_book/song_rate.dart';
import 'package:harcapp_core/song_book/song_reading.dart';
import 'package:harcapp_core/song_book/song_text.dart';

import 'published_songs_fixture.dart';

class _State implements SongReaderState{
  @override
  SongRate? rate;
  @override
  int chordShift;
  _State(this.chordShift);
}

SongContent _content(String chords) => SongContent(SongBody(parts: [SongStanza('a', chords)]));

void main(){

  group('SongContent', (){
    test('z mapy: tekst jak SongText, metadane jak w mapie', (){
      final Map map = {
        'title': 'Tytuł',
        'hid_titles': ['Ukryty', null],
        'text_authors': ['Ktoś'],
        'composers': ['Inny'],
        'release_date': '2001-02-03T00:00:00.000',
        'show_rel_date_day': false,
        'add_pers': [{'person': {'name': 'Ala'}, 'email_ref': 'ala@x.pl'}],
        'parts': [{'text': 'Raz\ndwa', 'chords': 'a\nC', 'shift': false}],
      };
      final content = SongContent.fromSongMap(map);
      final text = SongText.fromSongMap(map);
      expect(content.text, text.text);
      expect(content.chords, text.chords);
      expect(content.hasChords, isTrue);
      expect(content.hidTitles, ['Ukryty']);
      expect(content.authorsStr, 'Ktoś');
      expect(content.composersStr, 'Inny');
      expect(content.releaseDate, DateTime(2001, 2, 3));
      expect(content.showRelDateMonth, isTrue);
      expect(content.showRelDateDay, isFalse);
      expect(content.contribRefs.single.person!.name, 'Ala');
      expect(content.contribRefs.single.emailRef, 'ala@x.pl');
    });

    test('chwyty z samych odstępów to brak chwytów — wszędzie tak samo', (){
      final Map map = {
        'title': 'X',
        'parts': [{'text': 'Raz\ndwa', 'chords': '  \n \t', 'shift': false}],
      };
      final Song(:header, :content) = Song.fromMap('o!_x', map);
      expect(content.hasChords, isFalse);
      expect(header.hasChords, isFalse);
      expect(SongRaw.fromApiRespMap('o!_x', map).hasChords, isFalse);
      expect(SongRaw.fromApiRespMap('o!_x', map).content.hasChords, isFalse);
      expect(SongText(SongBody(parts: [SongStanza('a', ' C')])).hasChords, isTrue);
    });

    test('części: tekst i chwyty dopełnione do tej samej liczby linii', (){
      expect(paddedSongPart('a\nb\nc', 'C', false), ('a\nb\nc', 'C\n\n', false));
      expect(paddedSongPart('a', 'C\nG', true), ('a\n', 'C\nG', true));
      final text = SongText(SongBody(refren: SongStanza('\tb', 'G'), parts: [SongStanza('a', 'C'), SongRefrenRepeat(1)]));
      expect(text.text, 'a\n\n$kSongTabChar${kSongTabChar}b');
      expect(text.chords, 'C\n\nG');
    });

    test('powtórzenie refrenu bez refrenu — FormatException, nie wysypanie', (){
      expect(() => songPartsOf(const SongBody(parts: [SongRefrenRepeat(1)])), throwsFormatException);
      expect(() => Song.fromMap('o!_x', {'title': 'X', 'parts': [{'refren': 1}]}), throwsFormatException);
    });

    test('numeracja linii: puste linie bez numeru', (){
      final content = SongContent(SongBody(parts: [SongStanza('Raz\n\n  dwa\n\ntrzy', '')]));
      expect(content.lineNumList, [1, 1, 2, 2, 3]);
      expect(content.lineNumStr, '1\n\n2\n\n3');
      expect(content.lineCount, 5);
      expect(SongContent.empty.lineCount, 1);
    });

    // Podgląd w edytorze pokazuje to samo, co dotąd SongRaw.text i chords.
    test('SongRaw.content: tekst i chwyty jak SongRaw.text i chords', () async {
      for(final raw in await publishedSongRaws()){
        final content = raw.content;
        expect(content.text, raw.text, reason: raw.id);
        expect(content.chords, raw.chords, reason: raw.id);
        expect(content.hasChords, raw.hasChords, reason: raw.id);
        expect(content.authors, raw.authors, reason: raw.id);
        expect(content.parts.length, raw.songParts.length, reason: raw.id);
      }
    });

    test('SongRaw.content z bieżących części; refren pominięty, gdy wyłączony', (){
      final raw = SongRaw.empty(id: 'x')..title = 'Tytuł';
      raw.refrenPart = SongPart.from(SongElement('Ref', 'C', true));
      raw.songParts = [SongPart.from(SongElement('Raz\ndwa', 'a', false)), raw.refrenPart];
      expect(raw.content.parts, [('Raz\ndwa', 'a\n', false), ('   Ref', 'C', true)]);
      expect(raw.content.text, raw.text);
      // Tekst tak, jak go zapisano: kolejne refreny to jedno powtórzenie.
      raw.songParts.add(raw.refrenPart);
      expect(raw.content.body, SongBody(
        refren: SongStanza('Ref', 'C', shift: true),
        parts: [SongStanza('Raz\ndwa', 'a'), SongRefrenRepeat(2)],
      ));
      expect(raw.content.parts.length, 3);
      raw.songParts.removeLast();

      raw.songParts.first.setText('Trzy');
      expect(raw.content.text, startsWith('Trzy'));

      raw.hasRefren = false;
      expect(raw.content.parts.length, 1);
      expect(raw.content.text, raw.text);
      expect(raw.header.title, 'Tytuł');
      expect(raw.reading.content.text, raw.text);
      expect(raw.reading.state.chordShift, 0);
    });

    // Pola edytora startują od pustego wpisu — podgląd nie pokazuje dla nich etykiet.
    test('SongRaw.header i content: bez pustych wpisów, jak w zapisie', (){
      final raw = SongRaw.empty(id: 'x')
        ..title = ' Tytuł '
        ..authors = ['', ' Autor ']
        ..composers = ['  ']
        ..performers = ['']
        ..hidTitles = [''];
      expect(raw.header.title, 'Tytuł');
      expect(raw.header.performers, isEmpty);
      expect(raw.content.authors, ['Autor']);
      expect(raw.content.composers, isEmpty);
      expect(raw.content.hidTitles, isEmpty);
    });
  });

  group('SongReading', (){
    final header = SongHeader(id: 'o!_x', title: 'X');

    test('chwyty przesunięte o transpozycję czytelnika', (){
      final content = _content('a C\nG');
      expect(SongReading(header, content).chords, 'a C\nG');
      // Bez transpozycji — jak zapisano, bez upraszczania akordów.
      expect(SongReading(header, _content('Dadd11 a')).chords, 'Dadd11 a');
      expect(SongReading(header, content, _State(2)).chords, ChordShifter.run('a C\nG', 2));
      expect(SongReading(header, content, _State(2)).chords, 'h D\nA');
    });

    test('przesunięte chwyty liczone raz na treść i transpozycję', (){
      final content = _content('a C\nG');
      final state = _State(3);
      final String first = SongReading(header, content, state).chords;
      expect(SongReading(header, content, state).chords, same(first));

      state.chordShift = 5;
      final String other = SongReading(header, content, state).chords;
      expect(other, isNot(first));
      expect(SongReading(header, content, state).chords, same(other));

      // Inna treść — własna pamięć.
      final otherContent = _content('a C\nG');
      expect(SongReading(header, otherContent, state).chords, isNot(same(other)));
      expect(SongReading(header, otherContent, state).chords, other);
    });

  });
}

import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/song_book/db/song_rows.dart';
import 'package:harcapp_core/song_book/displayed_song.dart';
import 'package:harcapp_core/song_book/published_songs/db/published_songs_db.dart';
import 'package:harcapp_core/song_book/published_songs/db/song_from_rows.dart';
import 'package:harcapp_core/song_book/published_songs/tooling/published_songs_db_file.dart';
import 'package:harcapp_core/song_book/published_songs/tooling/published_songs_yaml.dart';
import 'package:harcapp_core/song_book/song.dart';
import 'package:harcapp_core/song_book/song_editor/song_draft.dart';
import 'package:harcapp_core/song_book/song_search_fields.dart';
import 'package:harcapp_core/song_book/song_text.dart';
import 'package:harcapp_core/song_book/song_user_state.dart';
import 'package:sqlite3/sqlite3.dart';

/// Piosenka w formacie `syl`: zwrotka, refren dwa razy, przejście bez tekstu.
Map<String, Object?> _sylSong() => {
  'title': 'Sylaby',
  'format': {'name': 'syl', 'version': 1},
  'refren': {'syl': '[B]Proszę, dowiedz się\n[F]Czemu jest mi tutaj [d]aż tak źle[a]_', 'shift': true},
  'parts': [
    {'syl': 'Wpatrzony w [B]białe snopy światła [F]\nBo jeśli [d]to ostatni [B]re[F]_js [a d]', 'shift': false},
    {'refren': 2},
    {'syl': '[G C2 G C2]', 'shift': false},
  ],
};

Matcher _formatError(String function, String message) => throwsA(isA<FormatException>()
    .having((e) => e.message, 'message', allOf(contains(function), contains(message))));

/// Stała transpozycja — bez magazynu stanu.
class _Shift implements SongUserStateStore{
  final int shift;
  _Shift(this.shift);
  @override
  SongUserState of(String id) => SongUserState(chordShift: shift);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main(){

  group('linia syl (SylLine)', (){
    test('chwyt na znaku, przedłużenie, pauza — miejsca w tekście bez znaczników', (){
      final SylLine line = SylLine.parse('Bo jeśli [d]to ostatni [B]re[F]_js [a d]');
      expect(line.text, 'Bo jeśli to ostatni rejs');
      expect(line.chords, [
        SylChords(['d'], SylPlace.onChar, 9),
        SylChords(['B'], SylPlace.onChar, 20),
        SylChords(['F'], SylPlace.prolonged, 22),
        SylChords(['a', 'd'], SylPlace.pause, 24),
      ]);
      expect(line.chordNames, ['d', 'B', 'F', 'a', 'd']);
    });

    test('pauza w środku, na początku i cała linia; przedłużenie na końcu', (){
      expect(SylLine.parse('mieście [C2] - co').text, 'mieście - co');
      expect(SylLine.parse('mieście [C2] - co').chords.single, SylChords(['C2'], SylPlace.pause, 8));
      expect(SylLine.parse('[a] Czego').text, 'Czego');
      expect(SylLine.parse('[a] Czego').chords.single, SylChords(['a'], SylPlace.pause, 0));
      expect(SylLine.parse('[G C2 G C2]').text, '');
      expect(SylLine.parse('[G C2 G C2]').chordNames, ['G', 'C2', 'G', 'C2']);
      expect(SylLine.parse('aż tak źle[a]_').chords.single, SylChords(['a'], SylPlace.prolonged, 10));
      expect(SylLine.parse('źle[a]_ [d]').chords, [
        SylChords(['a'], SylPlace.prolonged, 3),
        SylChords(['d'], SylPlace.pause, 3),
      ]);
      expect(SylLine.parse('').text, '');
    });

    test('zapis to odwrotność odczytu', (){
      for(final String line in [
        'Bo jeśli [d]to ostatni [B]re[F]_js [a d]',
        'Mijam o[B]statni promień słońca [F]',
        '[F]Czemu jest mi tutaj [d]aż tak źle[a]_',
        '[F]Nocą łatwiej mi to [d]przyznać je[a]_st',
        '[d]Zasępionych [B]głó[F]_w [a d]',
        'Jeśli dzisiaj znik[a]nę',
        'mieście [C2] - co',
        '[a] Czego',
        '[G C2 G C2]',
        '[B]re[F C]_js',
        'źle[a]_ [d]',
        'a [F] [C]b',
        'bez chwytów',
        '',
      ])
        expect(SylLine.parse(line).toSyl(), line, reason: line);
    });

    test('zły zapis — FormatException z nazwą funkcji', (){
      expect(() => SylLine.parse('źle[a]'), _formatError('SylLine.parse', 'przyklejony do końca słowa'));
      expect(() => SylLine.parse('[G][C2] x'), _formatError('SylLine.parse', 'dwa nawiasy obok siebie'));
      expect(() => SylLine.parse('re[F]_[C]_js'), _formatError('SylLine.parse', 'dwa nawiasy na jednym przedłużeniu'));
      expect(() => SylLine.parse('rejs [a] [d]'), _formatError('SylLine.parse', 'dwa nawiasy w jednym miejscu'));
      expect(() => SylLine.parse('[]x'), _formatError('SylLine.parse', 'pusty nawias'));
      expect(() => SylLine.parse('[a x'), _formatError('SylLine.parse', 'bez „]”'));
      expect(() => SylLine.parse('a] x'), _formatError('SylLine.parse', 'bez „[”'));
      expect(() => SylLine.parse('re_js'), _formatError('SylLine.parse', '„_” nie zaraz za nawiasem'));
      expect(() => SylLine.parse('x [a]_ y'), _formatError('SylLine.parse', 'bez głoski do przedłużenia'));
    });

    test('część: numer złej linii w błędzie', (){
      expect(() => SylText.parse('dobra [a]linia\nźle[a]'), _formatError('SylText.parse', 'linia 2'));
    });
  });

  group('część syl (SylText): tekst i chwyty starego formatu', (){
    test('tekst bez znaczników, chwyty linii po kolei — pauza na końcu linii w tej linii', (){
      final SylText syl = SylText.parse('Wpatrzony w [B]białe snopy światła [F]\nPóźną nocą pod [a]prąd\n[G C2]');
      expect(syl.text, 'Wpatrzony w białe snopy światła\nPóźną nocą pod prąd\n');
      expect(syl.chords, 'B F\na\nG C2');
    });
  });

  group('do pokazania (sylCells)', (){
    test('chwyt nad kawałkiem, przedłużenie jako _, pauza jako · na chwyt', (){
      expect(sylCells(SylLine.parse('Bo jeśli [d]to ostatni [B]re[F]_js [a d]')), [
        (chord: null, text: 'Bo jeśli '),
        (chord: 'd', text: 'to ostatni '),
        (chord: 'B', text: 're'),
        (chord: 'F', text: '_js '),
        (chord: 'a', text: '· '),
        (chord: 'd', text: '·'),
      ]);
      expect(sylCells(SylLine.parse('[a] Czego[F C]_')), [
        (chord: 'a', text: '· Czego'),
        (chord: 'F C', text: '_'),
      ]);
      expect(sylCells(SylLine.parse('mieście [C2] - co')), [
        (chord: null, text: 'mieście '),
        (chord: 'C2', text: '· - co'),
      ]);
      expect(sylCells(SylLine.parse('bez chwytów')), [(chord: null, text: 'bez chwytów')]);
    });

    test('nazwy chwytów z zewnątrz (transpozycja), po kolei', (){
      expect(sylCells(SylLine.parse('[d]to [B]re[F C]_js'), ['e', 'C', 'G', 'D']), [
        (chord: 'e', text: 'to '),
        (chord: 'C', text: 're'),
        (chord: 'G D', text: '_js'),
      ]);
    });
  });

  group('format piosenki (SongFormat)', (){
    test('brak pola — stary, syl w wersji 1 — syl', (){
      expect(SongFormat.fromMap(null), SongFormat.lines);
      expect(SongFormat.fromMap({'name': 'syl', 'version': 1}), SongFormat.syl);
      expect(SongFormat.syl.toMap(), {'name': 'syl', 'version': 1});
      expect(SongFormat.lines.toMap(), isNull);
    });

    test('nieznany format albo wersja — FormatException z nazwą funkcji', (){
      expect(() => SongFormat.fromMap({'name': 'syl', 'version': 2}), _formatError('SongFormat.fromMap', 'wersji 2 nieobsługiwany'));
      expect(() => SongFormat.fromMap({'name': 'nuty', 'version': 1}), _formatError('SongFormat.fromMap', 'nieznany format „nuty”'));
      expect(() => SongFormat.fromMap('syl'), _formatError('SongFormat.fromMap', 'to nie mapa'));
      expect(() => Song.fromMap('o!_x', {..._sylSong(), 'format': {'name': 'syl', 'version': 2}}),
          _formatError('SongFormat.fromMap', 'nieobsługiwany'));
    });
  });

  group('piosenka w formacie syl (Song)', (){
    test('odczyt: strofy z syl, tekst i chwyty wyliczone', (){
      final Song song = Song.fromMap('o!_sylaby', _sylSong());
      final SongBody body = song.content.body;
      expect(body.format, SongFormat.syl);
      expect(body.refren!.syl!.lines.length, 2);
      expect(song.content.text,
          'Wpatrzony w białe snopy światła\nBo jeśli to ostatni rejs\n\n'
          '   Proszę, dowiedz się\n   Czemu jest mi tutaj aż tak źle\n\n'
          '   Proszę, dowiedz się\n   Czemu jest mi tutaj aż tak źle\n\n');
      expect(song.content.chords, 'B F\nd B F a d\n\nB\nF d a\n\nB\nF d a\n\nG C2 G C2');
      expect(song.content.sylParts!.map((p) => (p.shifted, p.isRefren)), [(false, false), (true, true), (true, true), (false, false)]);
      expect(song.header.hasChords, isTrue);
    });

    test('zapis to odwrotność odczytu — w mapie, w JSON i w YAML', (){
      final Map<String, Object?> map = _sylSong();
      final Song song = Song.fromMap('o!_sylaby', map);
      expect(song.toMap(), {...Song.fromMap('o!_x', {'title': 'Sylaby'}).toMap(), ...map});
      expect(jsonEncode(song.toMap().keys.toList()).indexOf('format') < jsonEncode(song.toMap().keys.toList()).indexOf('refren'), isTrue);
      final Song fromJson = Song.fromMap('o!_sylaby', jsonDecode(jsonEncode(song.toMap())) as Map);
      expect(fromJson.sameAs(song), isTrue);
      expect(fromJson.content.body, song.content.body);
      final (id, yamlMap) = songFromYaml(songToYaml('o!_sylaby', song.toMap()));
      expect(id, 'o!_sylaby');
      expect(Song.fromMap(id, yamlMap).content.body, song.content.body);
      expect(jsonEncode(yamlMap), jsonEncode(song.toMap()));
    });

    test('Pastempomat ze śpiewnika: zapis YAML bez zmian, każda linia się czyta', (){
      final File file = File('songs/official/o!_pastempomat.yaml');
      final (id, map) = songFromYaml(file.readAsStringSync());
      final Song song = Song.fromMap(id, map);
      expect(song.content.body.format, SongFormat.syl);
      expect(songToYaml(id, song.toMap()), file.readAsStringSync());
      expect(song.content.text, isNot(contains('[')));
      expect(song.content.text, isNot(contains('_')));
    });

    test('klucze drugiego formatu albo brak syl — błąd z nazwą funkcji', (){
      expect(() => Song.fromMap('o!_x', {..._sylSong(), 'parts': [{'text': 'a', 'chords': '', 'shift': false}]}),
          _formatError('SongBody.fromSongMap', 'w piosence w formacie syl'));
      expect(() => Song.fromMap('o!_x', {'title': 'X', 'parts': [{'syl': '[a]x', 'shift': false}]}),
          _formatError('SongBody.fromSongMap', 'bez formatu syl'));
      expect(() => Song.fromMap('o!_x', {..._sylSong(), 'parts': [{'shift': false}]}),
          _formatError('SongBody.fromSongMap', 'bez „syl”'));
      expect(() => Song.fromMap('o!_x', {..._sylSong(), 'parts': [{'syl': 'źle[a]', 'shift': false}]}),
          _formatError('SylLine.parse', 'przyklejony'));
    });

    test('stary format bez zmian: bez klucza format, równość i zapis jak dotąd', (){
      final Map<String, Object?> map = {'title': 'X', 'parts': [{'text': 'Raz', 'chords': 'a', 'shift': false}]};
      final Song song = Song.fromMap('o!_x', map);
      expect(song.content.body.format, SongFormat.lines);
      expect(song.content.sylParts, isNull);
      expect(song.toMap().containsKey('format'), isFalse);
      expect(identical(song.inLines, song), isTrue);
    });
  });

  group('syl → stary format (inLines)', (){
    test('tekst i chwyty przy linijkach, bez format i syl; ta sama treść do pokazania', (){
      final Song song = Song.fromMap('o!_sylaby', _sylSong());
      final Song lines = song.inLines;
      final Map<String, Object?> map = lines.toMap();
      expect(map.containsKey('format'), isFalse);
      expect(map['refren'], {'text': 'Proszę, dowiedz się\nCzemu jest mi tutaj aż tak źle', 'chords': 'B\nF d a', 'shift': true});
      expect(map['parts'], [
        {'text': 'Wpatrzony w białe snopy światła\nBo jeśli to ostatni rejs', 'chords': 'B F\nd B F a d', 'shift': false},
        {'refren': 2},
        {'text': '', 'chords': 'G C2 G C2', 'shift': false},
      ]);
      expect(lines.content.text, song.content.text);
      expect(lines.content.chords, song.content.chords);
      expect(lines.header.title, song.header.title);
      // Stara apka czyta to jak każdą piosenkę.
      expect(Song.fromMap('o!_sylaby', jsonDecode(jsonEncode(map)) as Map).sameAs(lines), isTrue);
    });

    test('edytor dostaje stary format', (){
      final SongDraft raw = SongDraft.fromSong(Song.fromMap('o!_sylaby', _sylSong()));
      final Song edited = raw.toSong();
      expect(edited.content.body.format, SongFormat.lines);
      expect(edited.content.text, Song.fromMap('o!_sylaby', _sylSong()).content.text);
      expect(edited.content.chords, Song.fromMap('o!_sylaby', _sylSong()).content.chords);
    });
  });

  group('transpozycja i szukanie', (){
    test('chwyty po transpozycji tak samo jak w starym formacie, po kolei', (){
      final Song song = Song.fromMap('o!_sylaby', _sylSong());
      final DisplayedSong shifted = DisplayedSong(song, _Shift(2));
      expect(shifted.chords, song.inLines.content.chordsShiftedBy(2));
      // Polska notacja: B to B♭, więc o dwa półtony wyżej — C.
      expect(shifted.chords.split('\n').first, 'C G');
      expect(shifted.chords.split(RegExp(r'\s+')).where((s) => s.isNotEmpty).length,
          song.content.chords.split(RegExp(r'\s+')).where((s) => s.isNotEmpty).length);
    });

    test('szukanie po tekście bez znaczników', (){
      final Song song = Song.fromMap('o!_sylaby', _sylSong());
      final SongSearchFields fields = SongSearchFields.of(song);
      expect(fields.text, isNot(contains('[')));
      expect(fields.text, isNot(contains('_')));
      expect(fields.text, contains('ostatni rejs'));
      expect(fields.text, isNot(contains('re js')));
      expect(fields.match('ostatni rejs'), isNotNull);
    });
  });

  group('baza śpiewnika', (){
    late Directory tmp;
    setUpAll(() => tmp = Directory.systemTemp.createTempSync('syl_db_'));
    tearDownAll(() => tmp.deleteSync(recursive: true));

    test('piosenka syl wraca z bazy bez strat; format w osobnej tabeli, chwyty z syl', () async {
      final String path = '${tmp.path}/songs.db';
      final Map<String, Object?> old = {'title': 'Stara', 'parts': [{'text': 'Raz', 'chords': 'a', 'shift': false}]};
      await PublishedSongsDbFile.build(PublishedSongsYaml([('o!_stara', old), ('o!_sylaby', _sylSong())], []), path);
      final List<Song> read = await PublishedSongsDbFile.read(path);
      final Song syl = read.singleWhere((s) => s.id == 'o!_sylaby');
      expect(syl.sameAs(Song.fromMap('o!_sylaby', _sylSong())), isTrue);
      expect(syl.content.body, Song.fromMap('o!_sylaby', _sylSong()).content.body);
      expect(read.singleWhere((s) => s.id == 'o!_stara').content.body.format, SongFormat.lines);

      final PublishedSongsDb db = PublishedSongsDb(NativeDatabase.opened(sqlite3.open(path, mode: OpenMode.readOnly)));
      try {
        expect([for(final r in await db.select(db.songFormats).get()) (r.songId, r.name, r.version)], [('o!_sylaby', 'syl', 1)]);
        final List<SongPartRow> parts = await (db.select(db.songParts)..where((p) => p.songId.equals('o!_sylaby'))).get();
        expect(parts.first.partText, '[B]Proszę, dowiedz się\n[F]Czemu jest mi tutaj [d]aż tak źle[a]_');
        expect(parts.where((p) => p.kind != SongPartKind.refrenRepeat).map((p) => p.chords).toSet(), {''});
        // Szukanie po tekście bez znaczników.
        expect((await db.search('ostatni rejs', pools: {SongPool.official})).keys, ['o!_sylaby']);
      } finally {
        await db.close();
      }
    });

    test('zepsuty wiersz — FormatException z id', (){
      SongRow song(String id) => SongRow(
        id: id, title: 'X', hidTitles: '[]', authors: '[]', composers: '[]', performers: '[]',
        tags: '[]', origins: '[]', showRelDateMonth: true, showRelDateDay: true,
      );
      SongPartRow verse(String id, String text, String chords) =>
          SongPartRow(songId: id, position: 0, kind: SongPartKind.verse, partText: text, chords: chords, shift: false);
      final rows = songRows(Song.fromMap('o!_a', _sylSong()), position: 0);
      expect(rows.parts.first.chords, const Value(''));
      expect(() => songsFromRows([song('o!_a')], [verse('o!_a', '[a]x', 'a')], const [],
          formats: [const SongFormatRow(songId: 'o!_a', name: 'syl', version: 1)]),
          throwsA(isA<FormatException>().having((e) => e.message, 'message', allOf(startsWith('o!_a: '), contains('chwyty w części')))));
      expect(() => songsFromRows([song('o!_a')], [verse('o!_a', '[a]x', '')], const [],
          formats: [const SongFormatRow(songId: 'o!_a', name: 'syl', version: 7)]),
          throwsA(isA<FormatException>().having((e) => e.message, 'message', allOf(startsWith('o!_a: '), contains('SongFormat.fromMap')))));
      expect(() => songsFromRows([song('o!_a')], [verse('o!_a', 'źle[a]', '')], const [],
          formats: [const SongFormatRow(songId: 'o!_a', name: 'syl', version: 1)]),
          throwsA(isA<FormatException>().having((e) => e.message, 'message', contains('SylLine.parse'))));
    });
  });

}

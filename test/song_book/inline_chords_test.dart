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

/// Piosenka w formacie `inline`: zwrotka, refren dwa razy, przejście bez tekstu.
Map<String, Object?> _inlineSong() => {
  'title': 'Sylaby',
  'format': {'name': 'inline', 'version': 1},
  'refren': {'text': '[B]Proszę, dowiedz się\n[F]Czemu jest mi tutaj [d]aż tak źle[a]_', 'shift': true},
  'parts': [
    {'text': 'Wpatrzony w [B]białe snopy światła [F]\nBo jeśli [d]to ostatni [B]re[F]_js [a d]', 'shift': false},
    {'refren': 2},
    {'text': '[G C2 G C2]', 'shift': false},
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

  group('linia z chwytami (InlineLine)', (){
    test('chwyt na znaku, przedłużenie, pauza — miejsca w tekście bez znaczników', (){
      final InlineLine line = InlineLine.parse('Bo jeśli [d]to ostatni [B]re[F]_js [a d]');
      expect(line.text, 'Bo jeśli to ostatni rejs');
      expect(line.chords, [
        InlineChordGroup(['d'], InlineChordPlace.onChar, 9),
        InlineChordGroup(['B'], InlineChordPlace.onChar, 20),
        InlineChordGroup(['F'], InlineChordPlace.prolonged, 22),
        InlineChordGroup(['a', 'd'], InlineChordPlace.pause, 24),
      ]);
      expect(line.chordNames, ['d', 'B', 'F', 'a', 'd']);
    });

    test('pauza w środku, na początku i cała linia; przedłużenie na końcu', (){
      expect(InlineLine.parse('mieście [C2] - co').text, 'mieście - co');
      expect(InlineLine.parse('mieście [C2] - co').chords.single, InlineChordGroup(['C2'], InlineChordPlace.pause, 8));
      expect(InlineLine.parse('[a] Czego').text, 'Czego');
      expect(InlineLine.parse('[a] Czego').chords.single, InlineChordGroup(['a'], InlineChordPlace.pause, 0));
      expect(InlineLine.parse('[G C2 G C2]').text, '');
      expect(InlineLine.parse('[G C2 G C2]').chordNames, ['G', 'C2', 'G', 'C2']);
      expect(InlineLine.parse('aż tak źle[a]_').chords.single, InlineChordGroup(['a'], InlineChordPlace.prolonged, 10));
      expect(InlineLine.parse('źle[a]_ [d]').chords, [
        InlineChordGroup(['a'], InlineChordPlace.prolonged, 3),
        InlineChordGroup(['d'], InlineChordPlace.pause, 3),
      ]);
      expect(InlineLine.parse('').text, '');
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
        expect(InlineLine.parse(line).encode(), line, reason: line);
    });

    test('spacja na końcu linii za pauzą znika; odczyt zapisu daje to samo', (){
      for(final (String line, String encoded) in [
        ('a [F] ', 'a [F]'),
        ('[a] ', '[a]'),
        ('a [F]  ', 'a [F]  '),
      ]){
        final InlineLine parsed = InlineLine.parse(line);
        expect(parsed.encode(), encoded, reason: line);
        expect(InlineLine.parse(parsed.encode()), parsed, reason: line);
      }
      expect(InlineLine.parse('a [F] ').text, 'a');
    });

    test('chwyty w nawiasie oddzielone dowolnym odstępem', (){
      expect(InlineLine.parse('rejs [a\td]').chordNames, ['a', 'd']);
    });

    test('zły zapis — FormatException z nazwą funkcji', (){
      expect(() => InlineLine.parse('źle[a]'), _formatError('InlineLine.parse', 'przyklejony do końca słowa'));
      expect(() => InlineLine.parse('[G][C2] x'), _formatError('InlineLine.parse', 'dwa nawiasy obok siebie'));
      expect(() => InlineLine.parse('re[F]_[C]_js'), _formatError('InlineLine.parse', 'dwa nawiasy na jednym przedłużeniu'));
      expect(() => InlineLine.parse('rejs [a] [d]'), _formatError('InlineLine.parse', 'dwa nawiasy w jednym miejscu'));
      expect(() => InlineLine.parse('[a] [b]'), _formatError('InlineLine.parse', 'dwa nawiasy w jednym miejscu'));
      expect(() => InlineLine.parse('x [a] [b]'), _formatError('InlineLine.parse', 'dwa nawiasy w jednym miejscu'));
      expect(() => InlineLine.parse('[]x'), _formatError('InlineLine.parse', 'pusty nawias'));
      expect(() => InlineLine.parse('[a x'), _formatError('InlineLine.parse', 'bez „]”'));
      expect(() => InlineLine.parse('a] x'), _formatError('InlineLine.parse', 'bez „[”'));
      expect(() => InlineLine.parse('re_js'), _formatError('InlineLine.parse', '„_” nie zaraz za nawiasem'));
      expect(() => InlineLine.parse('x [a]_ y'), _formatError('InlineLine.parse', 'bez głoski do przedłużenia'));
    });

    test('część: numer złej linii w błędzie', (){
      expect(() => InlineText.parse('dobra [a]linia\nźle[a]'), _formatError('InlineText.parse', 'linia 2'));
    });
  });

  group('część z chwytami (InlineText): tekst i chwyty formatu column', (){
    test('tekst bez znaczników, chwyty linii po kolei — pauza na końcu linii w tej linii', (){
      final InlineText inline = InlineText.parse('Wpatrzony w [B]białe snopy światła [F]\nPóźną nocą pod [a]prąd\n[G C2]');
      expect(inline.text, 'Wpatrzony w białe snopy światła\nPóźną nocą pod prąd\n');
      expect(inline.chords, 'B F\na\nG C2');
    });
  });

  group('do pokazania (inlineCells)', (){
    test('chwyt nad kawałkiem, przedłużenie jako _, pauza — osobny kawałek na chwyt, bez spacji obok', (){
      expect(inlineCells(InlineLine.parse('Bo jeśli [d]to ostatni [B]re[F]_js [a d]')), [
        (chord: null, text: 'Bo jeśli ', pause: false),
        (chord: 'd', text: 'to ostatni ', pause: false),
        (chord: 'B', text: 're', pause: false),
        (chord: 'F', text: '_js', pause: false),
        (chord: 'a', text: '', pause: true),
        (chord: 'd', text: '', pause: true),
      ]);
      expect(inlineCells(InlineLine.parse('[a] Czego[F C]_')), [
        (chord: 'a', text: 'Czego', pause: true),
        (chord: 'F C', text: '_', pause: false),
      ]);
      expect(inlineCells(InlineLine.parse('mieście [C2] - co')), [
        (chord: null, text: 'mieście', pause: false),
        (chord: 'C2', text: '- co', pause: true),
      ]);
      // Znak, który kiedyś oznaczał pauzę, to zwykły tekst.
      expect(inlineCells(InlineLine.parse('[a]·x')), [(chord: 'a', text: '·x', pause: false)]);
      expect(inlineCells(InlineLine.parse('bez chwytów')), [(chord: null, text: 'bez chwytów', pause: false)]);
    });

    test('transpozycja: każdy chwyt przesunięty, w tym samym miejscu', (){
      // Polska notacja: B to B♭, więc o dwa półtony wyżej — C.
      expect(inlineCells(InlineLine.parse('[d]to [B]re[F C]_js'), chordShift: 2), [
        (chord: 'e', text: 'to ', pause: false),
        (chord: 'C', text: 're', pause: false),
        (chord: 'G D', text: '_js', pause: false),
      ]);
    });
  });

  group('format piosenki (SongFormat)', (){
    test('nazwa i wersja; brak pola — column (zapis sprzed formatów), pole bez wartości — błąd', (){
      expect(Song.fromMap('o!_x', {'title': 'X'}).content.body.format, SongFormat.column);
      expect(() => Song.fromMap('o!_x', {'title': 'X', 'format': null}), _formatError('SongFormat.fromMap', 'to nie mapa'));
      expect(SongFormat.fromMap({'name': 'column', 'version': 1}), SongFormat.column);
      expect(SongFormat.fromMap({'name': 'inline', 'version': 1}), SongFormat.inline);
      expect(SongFormat.inline.toMap(), {'name': 'inline', 'version': 1});
      expect(SongFormat.column.toMap(), {'name': 'column', 'version': 1});
    });

    test('nieznany format albo wersja — FormatException z nazwą funkcji', (){
      expect(() => SongFormat.fromMap({'name': 'inline', 'version': 2}), _formatError('SongFormat.fromMap', 'wersji 2 nieobsługiwany'));
      expect(() => SongFormat.fromMap({'name': 'syl', 'version': 1}), _formatError('SongFormat.fromMap', 'nieznany format „syl”'));
      expect(() => SongFormat.fromMap({'name': 'nuty', 'version': 1}), _formatError('SongFormat.fromMap', 'nieznany format „nuty”'));
      expect(() => SongFormat.fromMap('inline'), _formatError('SongFormat.fromMap', 'to nie mapa'));
      expect(() => Song.fromMap('o!_x', {..._inlineSong(), 'format': {'name': 'inline', 'version': 2}}),
          _formatError('SongFormat.fromMap', 'nieobsługiwany'));
    });
  });

  group('piosenka w formacie inline (Song)', (){
    test('odczyt: strofy z chwytami w tekście, tekst i chwyty kolumny wyliczone', (){
      final Song song = Song.fromMap('o!_sylaby', _inlineSong());
      final SongBody body = song.content.body;
      expect(body.format, SongFormat.inline);
      expect(body.refren!.inline!.lines.length, 2);
      expect(song.content.text,
          'Wpatrzony w białe snopy światła\nBo jeśli to ostatni rejs\n\n'
          '   Proszę, dowiedz się\n   Czemu jest mi tutaj aż tak źle\n\n'
          '   Proszę, dowiedz się\n   Czemu jest mi tutaj aż tak źle\n\n');
      expect(song.content.chords, 'B F\nd B F a d\n\nB\nF d a\n\nB\nF d a\n\nG C2 G C2');
      expect(song.content.inlineParts!.map((p) => (p.shifted, p.isRefren)), [(false, false), (true, true), (true, true), (false, false)]);
      expect(song.header.hasChords, isTrue);
    });

    test('zapis to odwrotność odczytu — w mapie, w JSON i w YAML', (){
      final Map<String, Object?> map = _inlineSong();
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
      expect(song.content.body.format, SongFormat.inline);
      expect(songToYaml(id, song.toMap()), file.readAsStringSync());
      expect(song.content.text, isNot(contains('[')));
      expect(song.content.text, isNot(contains('_')));
    });

    test('chwyty obok tekstu albo brak tekstu — błąd z nazwą funkcji', (){
      expect(() => Song.fromMap('o!_x', {..._inlineSong(), 'parts': [{'text': 'a', 'chords': '', 'shift': false}]}),
          _formatError('SongBody.fromSongMap', '„chords” w piosence w formacie inline'));
      expect(() => Song.fromMap('o!_x', {..._inlineSong(), 'parts': [{'shift': false}]}),
          _formatError('SongBody.fromSongMap', 'bez „text”'));
      expect(() => Song.fromMap('o!_x', {..._inlineSong(), 'parts': [{'text': 'źle[a]', 'shift': false}]}),
          _formatError('InlineLine.parse', 'przyklejony'));
    });

    test('column: bez klucza format to column, zapis z formatem, zapis sprzed formatów jak dotąd', (){
      final Map<String, Object?> map = {'title': 'X', 'parts': [{'text': 'Raz', 'chords': 'a', 'shift': false}]};
      final Song song = Song.fromMap('o!_x', map);
      expect(song.content.body.format, SongFormat.column);
      expect(song.content.inlineParts, isNull);
      expect(song.toMap()['format'], {'name': 'column', 'version': 1});
      expect(song.toLegacyMap().containsKey('format'), isFalse);
      expect(identical(song.inColumn, song), isTrue);
    });

    test('YAML bez pola format albo z pustym polem — błąd z id', (){
      expect(() => songFromYaml('id: o!_x\ntitle: X\n'), _formatError('songFromYaml', 'o!_x: brak pola format'));
      expect(() => songFromYaml('id: o!_x\ntitle: X\nformat:\n'), _formatError('songFromYaml', 'o!_x: brak pola format'));
    });

    test('strofy niezgodne z formatem — asercja w SongBody', (){
      expect(() => SongBody(format: SongFormat.inline, parts: const [SongStanza('a', 'b')]), throwsA(isA<AssertionError>()));
      expect(() => SongBody(parts: [SongStanza.inline(InlineText.parse('[a]x'))]), throwsA(isA<AssertionError>()));
    });
  });

  group('inline → column (inColumn, toLegacyMap)', (){
    test('chwyty w kolumnie, zapis sprzed formatów bez pola format; ta sama treść do pokazania', (){
      final Song song = Song.fromMap('o!_sylaby', _inlineSong());
      final Song column = song.inColumn;
      expect(column.toMap()['format'], {'name': 'column', 'version': 1});
      final Map<String, Object?> map = song.toLegacyMap();
      expect(map.containsKey('format'), isFalse);
      expect(map['refren'], {'text': 'Proszę, dowiedz się\nCzemu jest mi tutaj aż tak źle', 'chords': 'B\nF d a', 'shift': true});
      expect(map['parts'], [
        {'text': 'Wpatrzony w białe snopy światła\nBo jeśli to ostatni rejs', 'chords': 'B F\nd B F a d', 'shift': false},
        {'refren': 2},
        {'text': '', 'chords': 'G C2 G C2', 'shift': false},
      ]);
      expect(column.content.text, song.content.text);
      expect(column.content.chords, song.content.chords);
      expect(column.header.title, song.header.title);
      // Stara apka czyta to jak każdą piosenkę.
      expect(Song.fromMap('o!_sylaby', jsonDecode(jsonEncode(map)) as Map).sameAs(column), isTrue);
    });

    test('edytor dostaje format column', (){
      final SongDraft raw = SongDraft.fromSong(Song.fromMap('o!_sylaby', _inlineSong()));
      final Song edited = raw.toSong();
      expect(edited.content.body.format, SongFormat.column);
      expect(edited.content.text, Song.fromMap('o!_sylaby', _inlineSong()).content.text);
      expect(edited.content.chords, Song.fromMap('o!_sylaby', _inlineSong()).content.chords);
    });
  });

  group('transpozycja i szukanie', (){
    test('chwyty po transpozycji tak samo jak w formacie column, po kolei', (){
      final Song song = Song.fromMap('o!_sylaby', _inlineSong());
      final DisplayedSong shifted = DisplayedSong(song, _Shift(2));
      expect(shifted.chords, song.inColumn.content.chordsShiftedBy(2));
      // Polska notacja: B to B♭, więc o dwa półtony wyżej — C.
      expect(shifted.chords.split('\n').first, 'C G');
      expect(shifted.chords.split(RegExp(r'\s+')).where((s) => s.isNotEmpty).length,
          song.content.chords.split(RegExp(r'\s+')).where((s) => s.isNotEmpty).length);
    });

    test('szukanie po tekście bez znaczników', (){
      final Song song = Song.fromMap('o!_sylaby', _inlineSong());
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
    setUpAll(() => tmp = Directory.systemTemp.createTempSync('inline_db_'));
    tearDownAll(() => tmp.deleteSync(recursive: true));

    test('piosenka inline wraca z bazy bez strat; format w osobnej tabeli, chwyty z tekstu', () async {
      final String path = '${tmp.path}/songs.db';
      final Map<String, Object?> old = {'title': 'Stara', 'format': {'name': 'column', 'version': 1}, 'parts': [{'text': 'Raz', 'chords': 'a', 'shift': false}]};
      await PublishedSongsDbFile.build(PublishedSongsYaml([('o!_stara', old), ('o!_sylaby', _inlineSong())], []), path);
      final List<Song> read = await PublishedSongsDbFile.read(path);
      final Song inline = read.singleWhere((s) => s.id == 'o!_sylaby');
      expect(inline.sameAs(Song.fromMap('o!_sylaby', _inlineSong())), isTrue);
      expect(inline.content.body, Song.fromMap('o!_sylaby', _inlineSong()).content.body);
      expect(read.singleWhere((s) => s.id == 'o!_stara').content.body.format, SongFormat.column);

      final PublishedSongsDb db = PublishedSongsDb(NativeDatabase.opened(sqlite3.open(path, mode: OpenMode.readOnly)));
      try {
        expect([for(final r in await db.select(db.songFormats).get()) (r.songId, r.name, r.version)], [('o!_stara', 'column', 1), ('o!_sylaby', 'inline', 1)]);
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
      final rows = songRows(Song.fromMap('o!_a', _inlineSong()), position: 0);
      expect(rows.parts.first.chords, const Value(''));
      expect(() => songsFromRows([song('o!_a')], [verse('o!_a', '[a]x', 'a')], const [],
          [const SongFormatRow(songId: 'o!_a', name: 'inline', version: 1)]),
          throwsA(isA<FormatException>().having((e) => e.message, 'message', allOf(startsWith('o!_a: '), contains('chwyty obok tekstu')))));
      expect(() => songsFromRows([song('o!_a')], [verse('o!_a', '[a]x', '')], const [],
          [const SongFormatRow(songId: 'o!_a', name: 'inline', version: 7)]),
          throwsA(isA<FormatException>().having((e) => e.message, 'message', allOf(startsWith('o!_a: '), contains('SongFormat.fromMap')))));
      expect(() => songsFromRows([song('o!_a')], [verse('o!_a', '[a]x', '')], const [], const []),
          throwsA(isA<FormatException>().having((e) => e.message, 'message', allOf(startsWith('o!_a: '), contains('bez formatu')))));
      expect(() => songsFromRows([song('o!_a')], [verse('o!_a', 'źle[a]', '')], const [],
          [const SongFormatRow(songId: 'o!_a', name: 'inline', version: 1)]),
          throwsA(isA<FormatException>().having((e) => e.message, 'message', contains('InlineLine.parse'))));
    });
  });

}

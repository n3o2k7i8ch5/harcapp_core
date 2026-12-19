import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/song_book/published_songs/tooling/published_songs_yaml.dart';
import 'package:harcapp_core/song_book/song.dart';
import 'package:harcapp_core/song_book/song_map_keys.dart';
import 'package:harcapp_core/song_book/song_text.dart';

/// Wszystko, co wie piosenka, w porównywalnej postaci — niezależnie od
/// [Song.toMap], żeby test zapisu nie sprawdzał sam siebie.
List<Object?> _fingerprint(Song song){
  final Song(:header, :content) = song;
  return [
    header.id, header.title, header.performers, header.tags, header.youtubeVideoId, header.hasChords,
    content.body.refren, content.body.parts, content.parts, content.text, content.chords,
    content.hidTitles, content.origins, content.authors, content.composers,
    content.releaseDate, content.showRelDateMonth, content.showRelDateDay,
    [for(final ref in content.contribRefs) [ref.person?.toApiJsonMap(), ref.emailRef, ref.userKeyRef]],
    content.contributorData?.toJsonMap(),
    content.basedOnSongId,
  ];
}

/// Piosenki do testów „złotych” zapisu: id → mapa z zewnątrz.
final Map<String, (String, Map<String, Object?>)> _goldenSongs = {
  // Własna piosenka z poprawiania, ze wszystkim, co zna kodek.
  'own_full': ('3f2a-own', {
    'title': 'Wszystko',
    'hid_titles': ['Ukryty tytuł'],
    'origins': [{'type': 'animation', 'value': 'Shrek'}],
    'text_authors': ['Autor'],
    'composers': ['Kompozytor'],
    'performers': ['Wykonawca'],
    'release_date': '2001-02-03T00:00:00.000',
    'show_rel_date_month': true,
    'show_rel_date_day': false,
    'yt_video_id': 'dQw4w9WgXcQ',
    'add_pers': [
      {'person': {'name': 'Ala'}, 'email_ref': 'ala@x.pl', 'user_key_ref': null},
      {'email_ref': null, 'user_key_ref': 'klucz'},
    ],
    'contributor_data': {
      'email': 'ala@x.pl',
      'contribution_date': '2026-12-01T10:00:00.000',
      'accepted_contribution_rules_version': '1',
    },
    'tags': ['Harcerskie'],
    'based_on_song_id': 'o!_pierwowzor',
    'refren': {'text': 'Ref', 'chords': 'C', 'shift': true},
    'parts': [
      {'text': 'Raz', 'chords': 'a', 'shift': false},
      {'refren': 2},
    ],
  }),
  // Najmniej, co bywa piosenką — zapis i tak ma wszystkie klucze starego
  // formatu.
  'minimal': ('o!_x', {'title': 'X'}),
  // Ze starej apki: link zamiast id filmu, śmieci w listach.
  'legacy': ('3f2a-old', {
    'title': 'Stara',
    'yt_link': 'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
    'performers': [null, 'Ktoś'],
    'tags': ['', 'Harcerskie'],
    'parts': [{'text': 'tekst', 'chords': '', 'shift': false}],
  }),
};

/// Klucze, których szukają parsery starszych apek (wzór pustej piosenki
/// wysyłanej przy synchronizacji). Zapis musi je mieć zawsze.
const List<String> _oldAppKeys = [
  'title', 'hid_titles', 'text_authors', 'composers', 'performers', 'release_date',
  'show_rel_date_month', 'show_rel_date_day', 'yt_video_id', 'add_pers', 'tags', 'parts',
];

void main(){

  final List<File> allYamlFiles = <File>[
    for(final String dir in const [PublishedSongsYaml.officialDir, PublishedSongsYaml.hiddenDir])
      for(final File file in Directory(dir).listSync().whereType<File>())
        if(file.path.endsWith(kSongYamlExtension)) file,
  ]..sort((File a, File b) => a.path.compareTo(b.path));

  group('zapis piosenki (Song.toMap)', (){
    test('próbka śpiewnika: zapis to plik YAML, a odczyt zapisu to ta sama piosenka', (){
      for(final (int i, File file) in allYamlFiles.indexed){
        if(i % 90 != 0) continue;
        final (String id, Map<String, Object?> map) = songFromYaml(file.readAsStringSync());
        final Song song = Song.fromMap(id, map);
        final Map<String, Object?> written = song.toMap();
        expect(written, equals(map), reason: id);
        expect(_fingerprint(Song.fromMap(id, written)), equals(_fingerprint(song)), reason: id);
        final Map decoded = jsonDecode(jsonEncode(written)) as Map;
        expect(_fingerprint(Song.fromMap(id, decoded)), equals(_fingerprint(song)), reason: id);
      }
    });

    test('refren, powtórzenia i wcięcie przechodzą bez zmian', (){
      final Map<String, Object?> map = {
        ...Song.fromMap('o!_x', {'title': 'X'}).toMap(),
        'refren': {'text': 'Ref', 'chords': 'C', 'shift': true},
        'parts': [
          {'text': 'Raz', 'chords': 'a', 'shift': true},
          {'refren': 2},
          {'text': 'Dwa', 'chords': '', 'shift': false},
          {'refren': 0},
        ],
      };
      final Song song = Song.fromMap('o!_x', map);
      expect(song.content.body, SongBody(
        refren: SongBlock('Ref', 'C', shift: true),
        parts: [SongBlock('Raz', 'a', shift: true), SongRefrenRepeat(2), SongBlock('Dwa', ''), SongRefrenRepeat(0)],
      ));
      expect(song.content.parts.map((p) => p.$3), [false, true, true, false]);
      expect(song.toMap(), map);
    });

    test('pierwowzór poprawki zostaje w zapisie; bez niego — bez klucza', (){
      final (id, map) = _goldenSongs['own_full']!;
      final Song song = Song.fromMap(id, map);
      expect(song.content.basedOnSongId, 'o!_pierwowzor');
      expect(song.toMap()[SongKeys.PARAM_BASED_ON_SONG_ID], 'o!_pierwowzor');
      expect(Song.fromMap('o!_x', {'title': 'X'}).toMap().containsKey(SongKeys.PARAM_BASED_ON_SONG_ID), isFalse);
    });

    test('zawsze z kluczami starego formatu — starsze apki go przeczytają', (){
      for(final (id, map) in _goldenSongs.values)
        expect(Song.fromMap(id, map).toMap().keys, containsAll(_oldAppKeys), reason: id);
    });

    // Zapis to format wymiany: synchronizacja, kod QR, plik. Zmiana
    // któregoś pliku to zmiana formatu — świadoma, z `--update-goldens`.
    for(final MapEntry(key: name, value: (id, map)) in _goldenSongs.entries)
      test('złoty zapis: $name', (){
        final File golden = File('test/song_book/goldens/song_to_map/$name.json');
        final String written = '${const JsonEncoder.withIndent('  ').convert(Song.fromMap(id, map).toMap())}\n';
        if(autoUpdateGoldenFiles) golden..createSync(recursive: true)..writeAsStringSync(written);
        expect(written, golden.readAsStringSync());
        // Do starszych apek (synchronizacja, QR) idzie to samo, ale bez pola format.
        final Map<String, Object?> legacy = (jsonDecode(written) as Map<String, Object?>)..remove('format');
        expect(Song.fromMap(id, map).toLegacyMap(), legacy);
      });
  });

  group('odczyt piosenki (Song.fromMap)', (){
    test('stary format zamieniony na wejściu', (){
      final (id, map) = _goldenSongs['legacy']!;
      final Song song = Song.fromMap(id, map);
      expect(song.header.youtubeVideoId, 'dQw4w9WgXcQ');
      expect(song.header.performers, ['Ktoś']);
      expect(song.header.tags, ['Harcerskie']);
      expect(song.toMap().containsKey('yt_link'), isFalse);
    });

    test('pula z id', (){
      expect(Song.fromMap('o!_x', {'title': 'X'}).pool, SongPool.official);
      expect(Song.fromMap('oc!_x', {'title': 'X'}).pool, SongPool.hidden);
      expect(Song.fromMap('3f2a', {'title': 'X'}).pool, SongPool.own);
    });

    test('bez tytułu — błąd', (){
      expect(() => Song.fromMap('o!_x', {'parts': []}), throwsA(anything));
    });
  });

  group('ta sama treść (Song.sameAs)', (){
    final (id, map) = _goldenSongs['own_full']!;
    final Song song = Song.fromMap(id, map);

    test('kolejność kluczy, stary format i id bez znaczenia', (){
      final Map<String, Object?> reversed = Map.fromEntries(map.entries.toList().reversed);
      expect(Song.fromMap(id, reversed).sameAs(song), isTrue);
      expect(Song.fromMap('inne-id', map).sameAs(song), isTrue);
      final (legacyId, legacy) = _goldenSongs['legacy']!;
      final Map<String, Object?> upgraded = {...legacy}..remove('yt_link');
      upgraded[SongKeys.PARAM_YT_VIDEO_ID] = 'dQw4w9WgXcQ';
      expect(Song.fromMap(legacyId, upgraded).sameAs(Song.fromMap(legacyId, legacy)), isTrue);
    });

    test('każde pole się liczy', (){
      for(final (key, value) in [
        ('title', 'Inny'), ('hid_titles', <String>[]), ('origins', <Object>[]), ('text_authors', ['B']),
        ('composers', <String>[]), ('performers', <String>[]), ('release_date', '2001-02-04T00:00:00.000'),
        ('show_rel_date_month', false), ('show_rel_date_day', true), ('yt_video_id', null),
        ('add_pers', <Object>[]), ('contributor_data', null), ('tags', <String>[]),
        ('based_on_song_id', 'o!_inny'), ('refren', {'text': 'Inny', 'chords': 'C', 'shift': true}),
        ('parts', [{'text': 'Raz', 'chords': 'a', 'shift': false}]),
      ])
        expect(Song.fromMap(id, {...map, key: value}).sameAs(song), isFalse, reason: key);
    });

    test('pominięte wartości domyślne to te same co podane wprost', (){
      final (minimalId, minimal) = _goldenSongs['minimal']!;
      final Song bare = Song.fromMap(minimalId, {'title': 'X'});
      expect(bare.sameAs(Song.fromMap(minimalId, minimal)), isTrue);
      expect(bare.sameAs(Song.fromMap(minimalId, {
        ...minimal, 'refren': null, 'origins': <Object>[], 'based_on_song_id': null,
      })), isTrue);
      expect(Song.fromMap('x', {'title': 'X', 'parts': [{'text': 't', 'chords': 'a'}]})
          .sameAs(Song.fromMap('x', {'title': 'X', 'parts': [{'text': 't', 'chords': 'a', 'shift': false}]})), isTrue);
      expect(Song.fromMap(id, {...map, 'release_date': '2001-02-03'}).sameAs(song), isTrue);
    });

    test('zmiana w głębi też się liczy', (){
      final List<Map<String, dynamic>> addPers = [for(final ref in map['add_pers'] as List) jsonDecode(jsonEncode(ref)) as Map<String, dynamic>];
      for(final (reason, changed) in [
        ('add_pers[0].person.name', {...map, 'add_pers': [
          <String, dynamic>{...addPers[0], 'person': <String, dynamic>{...addPers[0]['person'] as Map<String, dynamic>, 'name': 'Ola'}}, addPers[1],
        ]}),
        ('add_pers[0].email_ref', {...map, 'add_pers': [<String, dynamic>{...addPers[0], 'email_ref': 'ola@x.pl'}, addPers[1]]}),
        ('refren.shift', {...map, 'refren': {...map['refren'] as Map, 'shift': false}}),
        ('parts[1].refren', {...map, 'parts': [(map['parts'] as List)[0], {'refren': 3}]}),
      ])
        expect(Song.fromMap(id, changed).sameAs(song), isFalse, reason: reason);
    });

    test('ta sama piosenka', () => expect(song.sameAs(song), isTrue));
  });
}

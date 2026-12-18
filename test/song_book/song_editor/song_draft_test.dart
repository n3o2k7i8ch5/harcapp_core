import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/song_book/piosenkomat/piosenkomat_data.dart';
import 'package:harcapp_core/song_book/song.dart';
import 'package:harcapp_core/song_book/song_editor/providers.dart';
import 'package:harcapp_core/song_book/song_editor/song_draft.dart';
import 'package:harcapp_core/song_book/song_origin.dart';
import 'package:harcapp_core/song_book/song_text.dart';
import 'package:harcapp_core/values/people/contributor_ref.dart';

SongDraft _song({required bool hasRefren, String refrenText = '', String refrenChords = ''}) {
  final song = SongDraft.empty(id: 'test_id')
    ..title = 'Tytuł'
    ..hasRefren = hasRefren;
  song.refrenPart = SongPart(refrenText, refrenChords, true);
  song.songParts = [
    SongPart('Zwrotka', 'a d', false),
    SongPart.repeat(song.refrenPart),
  ];
  return song;
}

void main() {
  group('SongDraft.toMap', () {
    test('empty refrain: left out of the map, song.hasRefren untouched', () {
      final song = _song(hasRefren: true);

      final map = song.toMap();

      expect(song.hasRefren, isTrue);
      expect(map.containsKey('refren'), isFalse);
      expect(map['parts'], [
        {'text': 'Zwrotka', 'chords': 'a d', 'shift': false},
      ]);
      // Serialising again gives the same result.
      expect(song.toMap(), map);
    });

    test('normal song with a refrain: map unchanged', () {
      final song = _song(hasRefren: true, refrenText: 'Refren', refrenChords: 'C G');

      final map = song.toMap();

      expect(song.hasRefren, isTrue);
      expect(map['refren'], {'text': 'Refren', 'chords': 'C G', 'shift': true});
      expect(map['parts'], [
        {'text': 'Zwrotka', 'chords': 'a d', 'shift': false},
        {'refren': 1},
      ]);
    });

    test('hasRefren false: refrain left out and stays false', () {
      final song = _song(hasRefren: false, refrenText: 'Refren', refrenChords: 'C G');

      final map = song.toMap();

      expect(song.hasRefren, isFalse);
      expect(map.containsKey('refren'), isFalse);
      expect((map['parts'] as List).length, 1);
    });
  });

  group('SongDraft.fromSong', () {
    test('lists are copies: editing the draft works on const defaults and leaves the song alone', () {
      final song = Song(id: 'own-1', title: 'Tytuł', content: SongContent(SongBody.empty));
      final draft = SongDraft.fromSong(song);

      draft.contribRefs.add(const ContributorRef(emailRef: 'a@b.pl'));
      draft.tags..add('#Ognisko')..sort();
      draft.hidTitles.add('Inny tytuł');
      draft.authors.add('Autor');
      draft.composers.add('Kompozytor');
      draft.performers.add('Wykonawca');
      draft.origins.clear();

      expect(song.content.contribRefs, isEmpty);
      expect(song.header.tags, isEmpty);
      expect(song.content.hidTitles, isEmpty);
      expect(song.content.authors, isEmpty);
      expect(song.content.composers, isEmpty);
      expect(song.header.performers, isEmpty);
    });

    test('editing the draft of a filled song does not change the song', () {
      final song = Song(
        id: 'own-1', title: 'Tytuł', tags: ['#Ognisko'], performers: ['Wykonawca'],
        content: SongContent(SongBody.empty, authors: ['Autor'], contribRefs: [const ContributorRef(emailRef: 'a@b.pl')]),
      );
      final draft = SongDraft.fromSong(song);

      draft.tags.remove('#Ognisko');
      draft.performers.clear();
      draft.authors.add('Drugi');
      draft.contribRefs.removeAt(0);

      expect(song.header.tags, ['#Ognisko']);
      expect(song.header.performers, ['Wykonawca']);
      expect(song.content.authors, ['Autor']);
      expect(song.content.contribRefs, hasLength(1));
    });
  });

  group('SongDraft ↔ Song', () {
    final Song full = Song.fromMap('o!_ognisko@harcerze', {
      'title': 'Płonie ognisko',
      'hid_titles': ['Ognisko'],
      'origins': [SongOrigin(SongOriginType.film, 'Film').toJsonMap()],
      'text_authors': ['Autor'],
      'composers': ['Kompozytor'],
      'performers': ['Harcerze'],
      'release_date': DateTime(1990, 5, 3).toIso8601String(),
      'show_rel_date_month': true,
      'show_rel_date_day': false,
      'yt_video_id': 'abcdefghijk',
      'contrib_refs': [{'email_ref': 'a@b.pl', 'user_key_ref': null}],
      'tags': ['#Ognisko'],
      'based_on_song_id': 'o!_stare',
      'refren': {'text': 'Refren', 'chords': 'C G', 'shift': true},
      'parts': [
        {'text': 'Zwrotka', 'chords': 'a d', 'shift': false},
        {'refren': 2},
        {'text': 'Druga', 'chords': 'e', 'shift': true},
        {'refren': 1},
      ],
    });

    test('fromSong → toSong gives the same song', () {
      final Song back = SongDraft.fromSong(full).toSong();

      expect(back.id, full.id);
      expect(back.sameAs(full), isTrue);
      expect(back.toMap(), full.toMap());
    });

    test('fromMap → toMap is the codec map; piosenkomat data only on request, right after tags', () {
      final map = {
        ...full.toMap(),
        'piosenkomat': const PiosenkomatData(reviewNote: 'uwaga').toJsonMap(),
      };
      final draft = SongDraft.fromMap(full.id, jsonDecode(jsonEncode(map)) as Map);

      expect(draft.piosenkomatData?.reviewNote, 'uwaga');
      expect(jsonEncode(draft.toMap()), jsonEncode(full.toMap()));
      final keys = draft.toMap(withPiosenkomatData: true).keys.toList();
      expect(keys[keys.indexOf('tags') + 1], 'piosenkomat');
      expect(draft.songJson, jsonEncode(full.toLegacyMap()), reason: 'JSON jak piosenki własnej — bez pola format');
    });

    test('toSong corrects the parts and contributor addresses; asEntered keeps them as typed', () {
      final draft = SongDraft.empty(id: 'o!_x')
        ..title = '  Tytuł '
        ..contribRefs = [const ContributorRef(emailRef: ' Ala@Ma.PL '), const ContributorRef()];
      draft.songParts = [SongPart('ala  ma kota,', ' a d ', false)];

      final Song song = draft.toSong();
      expect(song.header.title, 'Tytuł');
      expect(song.content.body.parts.single, const SongStanza('Ala ma kota', 'a d'));
      expect(song.content.contribRefs.single.emailRef, 'ala@ma.pl');

      final Song entered = draft.asEntered();
      expect(entered.content.body.parts.single, const SongStanza('ala  ma kota,', ' a d '));
      expect(entered.content.contribRefs.single.emailRef, ' Ala@Ma.PL ');
    });

    test('toSong with another id; the draft keeps its own', () {
      final draft = SongDraft.fromSong(full);
      expect(draft.toSong(id: 'own-1').id, 'own-1');
      expect(draft.id, full.id);
    });
  });

  group('SongDraft copies', () {
    SongDraft filled() => SongDraft.fromSong(Song.fromMap('o!_x', {
      'title': 'Tytuł',
      'hid_titles': ['Ukryty'],
      'origins': [SongOrigin(SongOriginType.film, 'Film').toJsonMap()],
      'text_authors': ['Autor'],
      'composers': ['Kompozytor'],
      'performers': ['Wykonawca'],
      'tags': ['Turystyczne'],
      'add_pers': [{'email_ref': 'ala@ma.pl'}],
      'refren': {'text': 'Refren', 'chords': 'C', 'shift': true},
      'parts': [
        {'text': 'Zwrotka', 'chords': 'a', 'shift': false},
        {'refren': 2},
      ],
    }));

    /// Zmienia w miejscu wszystko, co edytor zmienia w miejscu.
    void edit(SongDraft draft){
      draft.hidTitles.add('x');
      draft.origins.add(const SongOrigin(SongOriginType.series, 'x'));
      draft.authors.add('x');
      draft.composers.add('x');
      draft.performers.add('x');
      draft.tags.add('x');
      draft.contribRefs.add(const ContributorRef(emailRef: 'x@x.pl'));
      draft.refrenPart.text = 'Zmieniony refren';
      draft.songParts.first.text = 'Zmieniona zwrotka';
      draft.songParts.add(SongPart('Nowa', 'd', false));
    }

    for(final (name, copyOf) in <(String, SongDraft Function(SongDraft))>[
      ('copy', (d) => d.copy()),
      ('copyAsCorrection', (d) => d.copyAsCorrection()),
      ('set', (d) => SongDraft.empty()..set(d)),
    ]){
      test('$name: editing the copy leaves the original alone and back', () {
        final original = filled();
        final String songJson = original.songJson;

        final copied = copyOf(original);
        edit(copied);
        expect(original.songJson, songJson);

        final again = copyOf(original);
        edit(original);
        expect(jsonEncode(again.toMap()['parts']), jsonEncode(filled().toMap()['parts']));
        expect(again.refrenPart.text, 'Refren');
      });

      test('$name: refrain repeats follow the refrain of the copy', () {
        final copied = copyOf(filled());
        expect([for(final part in copied.songParts) part.isRefren], [false, true, true]);
        copied.refrenPart.text = 'Nowy refren';
        expect(copied.songParts[1].text, 'Nowy refren');
        expect(copied.toSong().content.body.parts.last, const SongRefrenRepeat(2));
      });

      test('$name: the refrain itself among the parts is the refrain of the copy', () {
        final original = filled();
        original.songParts[1] = original.refrenPart;
        final copied = copyOf(original);
        expect(identical(copied.songParts[1], copied.refrenPart), isTrue);
        expect(copied.toSong().content.body, original.toSong().content.body);
      });

      test('$name: a repeat of another refrain gets its own content', () {
        final original = filled();
        final SongPart other = SongPart('Inny refren', 'G', true);
        original.songParts.add(SongPart.repeat(other));
        final String songJson = original.songJson;

        final copied = copyOf(original);
        copied.songParts.last.text = 'x';
        copied.refrenPart.text = 'y';
        expect(other.text, 'Inny refren');
        expect(original.songJson, songJson);
      });
    }
  });

  group('SongPart', () {
    test('refrenPart set to a repeat keeps the refrain it repeats', () {
      final SongPart other = SongPart('Ref', 'C', true);
      final draft = SongDraft.empty()..refrenPart = SongPart.repeat(other);
      final repeat = SongPart.repeat(draft.refrenPart);

      expect(identical(draft.refrenPart, other), isTrue);
      expect(repeat.isRefren, isTrue);
    });

    test('a repeat reads and edits the refrain it repeats', () {
      final draft = SongDraft.empty()..refrenPart = SongPart('Ref', 'C', true);
      final repeat = SongPart.repeat(draft.refrenPart);
      draft.songParts = [SongPart('Zwrotka', 'a', false), repeat];

      expect(repeat.isRefren, isTrue);
      expect(draft.refrenPart.isRefren, isTrue);
      expect(draft.songParts.first.isRefren, isFalse);
      expect(identical(SongPart.repeat(repeat).repeatedRefren, draft.refrenPart), isTrue);

      repeat.chords = 'G';
      expect(draft.refrenPart.chords, 'G');
      expect((repeat.text, repeat.shift), ('Ref', true));
    });

    test('copy is a separate part with the same content', () {
      final refren = SongPart('Ref', 'C', true);
      final copied = SongPart.repeat(refren).copy();
      expect(copied.repeatedRefren, isNull);
      copied.text = 'Inny';
      expect(refren.text, 'Ref');
    });

    test('isError from the content', () {
      expect(SongPart('Tekst', '', false).isError, isTrue);
      expect(SongPart('Tekst', 'a', false).isError, isFalse);
      expect(SongPart('x' * 53, 'a', false).isError, isTrue);
    });

    test('isError of a repeat follows its refrain', () {
      final refren = SongPart('Ref', 'C', true);
      final repeat = SongPart.repeat(refren);
      expect(repeat.isError, isFalse);
      refren.chords = '';
      expect((refren.isError, repeat.isError), (true, true));
      repeat.chords = 'C';
      expect((refren.isError, repeat.isError), (false, false));
    });
  });

  group('SongDraft.validate', () {
    test('valid draft: the song as the codec reads it back', () {
      final draft = SongDraft.empty(id: 'own-1')..title = 'Tytuł';
      draft.songParts = [SongPart('Zwrotka', 'a', false)];

      final result = draft.validate();

      expect(result.isValid, isTrue);
      expect(result.errors, isEmpty);
      expect(result.song!.sameAs(draft.toSong()), isTrue);
      expect(result.song!.id, 'own-1');
      expect(draft.validate(id: 'own-2').song!.id, 'own-2');
    });

    test('empty or blank title: missingTitle, no song', () {
      for(final title in ['', '   ']){
        final result = (SongDraft.empty(id: 'own-1')..title = title).validate();

        expect(result.isValid, isFalse);
        expect(result.song, isNull);
        expect(result.errors, [SongDraftError.missingTitle]);
      }
    });

    test('the song is what the codec reads back: origins trimmed, no empty tags', () {
      final draft = SongDraft.empty(id: 'own-1')
        ..title = 'Tytuł'
        ..origins = [const SongOrigin(SongOriginType.film, ' Shrek '), const SongOrigin(SongOriginType.series, '  ')]
        ..tags = ['', '#Ognisko'];

      final Song song = draft.validate().song!;
      final Song back = Song.fromMap(song.id, song.toMap());

      expect(song.content.origins, [const SongOrigin(SongOriginType.film, 'Shrek')]);
      expect(song.content.origins, back.content.origins);
      expect(song.header.tags, ['#Ognisko']);
      expect(song.header.tags, back.header.tags);
    });
  });

  group('editor flow', () {
    test('a song opened in the editor, edited through the provider, saved as a Song', () {
      final Song song = Song.fromMap('own-1', {
        'title': 'Stary tytuł',
        'parts': [{'text': 'Zwrotka', 'chords': 'a', 'shift': false}],
      });
      final prov = CurrentItemProvider(song: SongDraft.fromSong(song));

      prov.setTitle('Nowy tytuł');
      prov.song.songParts = [...prov.song.songParts, SongPart('Druga  zwrotka.', 'C', false)];
      prov.setPerformers(['Wykonawca', ' ']);

      expect(prov.titleController.text, 'Stary tytuł');
      final result = prov.song.validate();
      expect(result.isValid, isTrue);
      final Song saved = result.song!;
      expect(saved.id, 'own-1');
      expect(saved.header.title, 'Nowy tytuł');
      expect(saved.header.performers, ['Wykonawca']);
      expect(saved.content.body.parts, const [SongStanza('Zwrotka', 'a'), SongStanza('Druga zwrotka', 'C')]);
      // Piosenka, z której ruszył edytor, zostaje bez zmian.
      expect(song.header.title, 'Stary tytuł');
      expect(song.content.body.parts, hasLength(1));
    });
  });
}

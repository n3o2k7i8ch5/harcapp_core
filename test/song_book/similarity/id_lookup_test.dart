import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/song_book/piosenkomat/piosenkomat_data.dart';
import 'package:harcapp_core/song_book/similarity/similarity.dart';
import 'package:harcapp_core/song_book/song_editor/correction_target.dart';
import 'package:harcapp_core/song_book/song_editor/song_draft.dart';
import 'package:harcapp_core/song_book/song_element.dart';

import 'drafts.dart';

SongDraft _song(String id, {String title = 'Barka'}) {
  final s = SongDraft.empty(id: id);
  s.title = title;
  s.hasRefren = false;
  s.songParts = [
    SongPart.from(SongElement('Pan kiedyś stanął nad brzegiem', 'a d', false)),
  ];
  return s;
}

SongDraft _correctionOf(String targetId) => _song('o!_barka_poprawiona')
  ..piosenkomatData = PiosenkomatData(
    kind: SubmissionKind.correction,
    correctionTarget: targetId,
  );

void main() {
  group(
    'SimilarityIndex.lookupId: jedno wyszukiwanie po id, z informacją jak trafiło',
    () {
      test('dokładnie to id → fakt', () {
        final index = draftIndex([_song('o!_barka@sdm')]);
        final hit = index.lookupId('o!_barka@sdm')!;
        expect(hit.how, IdLookup.exact);
        expect(hit.isGuessed, isFalse);
      });

      test('id sprzed zmiany wykonawcy → trafienie bez @wykonawca, domysł', () {
        final index = draftIndex([_song('o!_barka@sdm')]);
        final hit = index.lookupId('o!_barka@dom')!;
        expect(hit.how, IdLookup.withoutPerformer);
        expect(hit.isGuessed, isTrue);
        expect(hit.songs.single.id, 'o!_barka@sdm');
      });

      test(
        'bez wykonawcy pasuje kilka różnych → niejednoznaczne, nic nie wybieramy',
        () {
          final index = draftIndex([
            _song('o!_barka@sdm'),
            _song('o!_barka@zespol'),
          ]);
          final hit = index.lookupId('o!_barka@dom')!;
          expect(hit.how, IdLookup.ambiguous);
          expect(
            hit.songs.map((s) => s.id),
            unorderedEquals(['o!_barka@sdm', 'o!_barka@zespol']),
          );
          expect(
            index.byId('o!_barka@dom'),
            isNull,
            reason: 'nie pierwsza z brzegu',
          );
        },
      );

      test('nic nie pasuje, puste id → brak', () {
        final index = draftIndex([_song('o!_barka@sdm')]);
        expect(index.lookupId('o!_inna'), isNull);
        expect(index.lookupId(''), isNull);
      });
    },
  );

  group(
    'correctionTargetLookupOf: cel poprawki razem ze znacznikiem domysłu',
    () {
      test('dokładne id → nie domysł', () {
        final index = draftIndex([_song('o!_barka@sdm')]);
        final found =
            correctionTargetLookupOf(_correctionOf('o!_barka@sdm'), index)!;
        expect(found.song.id, 'o!_barka@sdm');
        expect(found.guessed, isFalse);
      });

      test('id sprzed zmiany wykonawcy → domysł', () {
        final index = draftIndex([_song('o!_barka@sdm')]);
        final found =
            correctionTargetLookupOf(_correctionOf('o!_barka@dom'), index)!;
        expect(found.song.id, 'o!_barka@sdm');
        expect(found.guessed, isTrue);
        expect(
          correctionTargetOf(_correctionOf('o!_barka@dom'), index)?.id,
          'o!_barka@sdm',
        );
      });

      test(
        'cel zgadnięty przez piosenkomat → domysł, choć id pasuje dokładnie',
        () {
          final index = draftIndex([_song('o!_barka@sdm')]);
          final song = _song('o!_barka_poprawiona')
            ..piosenkomatData = PiosenkomatData(
              kind: SubmissionKind.correction,
              correctionTarget: 'o!_barka@sdm',
              correctionTargetGuessed: true,
            );
          final found = correctionTargetLookupOf(song, index)!;
          expect(found.song.id, 'o!_barka@sdm');
          expect(
            found.guessed,
            isTrue,
            reason:
                'narzędzie zapisuje id już rozwiązane — o domyśle mówi znacznik',
          );
        },
      );

      test('niejednoznaczne → brak celu', () {
        final index = draftIndex([
          _song('o!_barka@sdm'),
          _song('o!_barka@zespol'),
        ]);
        expect(
          correctionTargetLookupOf(_correctionOf('o!_barka@dom'), index),
          isNull,
        );
      });
    },
  );

  group('SongIdIndex: same id, te same reguły co w SimilarityIndex', () {
    test('lookupId daje to samo, co pełny indeks', () {
      final songs = [
        _song('o!_barka@sdm'),
        _song('o!_barka@dom'),
        _song('o!_inna@x'),
      ];
      final ids = SongIdIndex<SongDraft>(songs, (s) => s.id);
      final full = draftIndex(songs);
      for (final id in [
        'o!_barka@sdm',
        'o!_barka@nikt',
        'o!_inna@y',
        'o!_brak',
        '',
      ]) {
        expect(ids.lookupId(id)?.how, full.lookupId(id)?.how, reason: id);
        expect(ids.lookupId(id)?.songs, full.lookupId(id)?.songs, reason: id);
      }
    });

    test('allByExactId: tylko dokładnie to id — bez rundy bez @wykonawca', () {
      final a = _song('o!_barka@sdm');
      final b = _song('o!_barka@sdm');
      final ids = SongIdIndex<SongDraft>([a, b, _song('o!_barka@dom')], (s) => s.id);
      expect(ids.allByExactId('o!_barka@sdm'), [a, b]);
      expect(
        ids.allByExactId('o!_barka@nikt'),
        isEmpty,
        reason: 'pasuje tylko bez wykonawcy — to nie kolizja id',
      );
    });

    test('correctionTargetOf działa na samym indeksie id', () {
      final target = _song('o!_barka@sdm');
      expect(
        correctionTargetOf(
          _correctionOf('o!_barka@sdm'),
          SongIdIndex<SongDraft>([target], (s) => s.id),
        ),
        same(target),
      );
    });
  });

  group('SimilarityIndex: odcisk podaje budujący', () {
    test('podany odcisk trafia do indeksu bez przeliczania', () {
      final song = _song('o!_barka@sdm');
      final profile = profileOf(song);
      final index = SimilarityIndex<SongDraft>([(song: song, profile: profile)]);
      expect(index.profiles.single, same(profile));
    });

    test('odciski z poprzedniego indeksu dają ten sam wynik, co policzone od nowa', () {
      final songs = [
        _song('o!_a', title: 'Barka'),
        _song('o!_b', title: 'Barka'),
      ];
      final fresh = draftIndex(songs);
      final reused = SimilarityIndex<SongDraft>([
        for (var i = 0; i < songs.length; i++) (song: songs[i], profile: fresh.profiles[i]),
      ]);
      final probe = profileOf(_song('o!_c', title: 'Barka'));
      expect(
        reused.matches(probe).map((m) => m.song),
        fresh.matches(probe).map((m) => m.song),
      );
    });
  });
}

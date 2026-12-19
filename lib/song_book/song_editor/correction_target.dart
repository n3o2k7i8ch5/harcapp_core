/// Pierwowzór poprawki: którą piosenkę szkic deklaruje, że poprawia. Tu,
/// a nie w module podobieństwa — deklarację niosą tylko szkice
/// (`basedOnSongId`, ślad piosenkomatu); samo szukanie po id jest wspólne.
library;

import 'package:harcapp_core/song_book/piosenkomat/piosenkomat_data.dart';
import 'package:harcapp_core/song_book/similarity/similarity.dart';

import 'song_draft.dart';

/// Którą piosenkę z [index] [song] **deklaruje**, że poprawia — albo `null`,
/// gdy nic nie deklaruje albo pierwowzoru nie ma w indeksie.
///
/// Szukamy **po id, nie po tytule**: poprawka wolno zmienia tytuł, a dalej
/// dotyczy tej samej piosenki. Dwa źródła deklaracji: `correctionTarget` ze
/// śladu piosenkomatu i `basedOnSongId` z JSON-a piosenki (piosenka własna
/// pamięta, z czego powstała). Sama kolizja id deklaracją **nie jest** — nowa
/// piosenka o zajętym id to konflikt, nie poprawka; o nim mówi dowód
/// [SameId] w [SimilarityIndex.matches].
T? correctionTargetOf<T>(SongDraft song, SongIdLookup<T> index) =>
    correctionTargetLookupOf(song, index)?.song;

/// To samo, co [correctionTargetOf], plus **czy to domysł**: pierwowzór
/// znaleziony dopiero bez członu `@wykonawca` ([IdLookup.withoutPerformer])
/// albo cel, który piosenkomat sam zgadł (`correction_target_guessed`).
/// Przy kilku pasujących bez wykonawcy nic nie wybieramy — `null`.
({T song, bool guessed})? correctionTargetLookupOf<T>(
    SongDraft song, SongIdLookup<T> index) {
  final data = song.piosenkomatData;
  final basedOnSongId = song.basedOnSongId;

  // Ślad piosenkomatu jest rozstrzygający: piosenka zgłoszona jako „nowa”
  // nie jest poprawką, choćby niosła `basedOnSongId` — przerobiona z cudzej
  // i wysłana jako nowa też je ma, a to żadna deklaracja.
  if (data != null && data.kind != SubmissionKind.correction) return null;

  // Po wszystkich pod tym id, nie po pierwszym: w warsztacie id się
  // powtarza, a sąsiad pod tym samym id to kolizja, nie pierwowzór — tak
  // samo jak sama piosenka.
  ({T song, bool guessed})? declared(String? id) {
    if (id == null || id.isEmpty) return null;
    final hit = index.lookupId(id);
    if (hit == null || hit.how == IdLookup.ambiguous) return null;
    for (final found in hit.songs) {
      if (!identical(found, song)) return (song: found, guessed: hit.isGuessed);
    }
    return null;
  }

  // Piosenkomat zapisuje id już rozwiązane, więc lookup trafia po nim
  // dokładnie — o tym, że cel zgadł, mówi dopiero jego znacznik.
  if (declared(data?.correctionTarget) case final hit?) {
    return (song: hit.song, guessed: hit.guessed || data!.correctionTargetGuessed);
  }
  return declared(basedOnSongId);
}

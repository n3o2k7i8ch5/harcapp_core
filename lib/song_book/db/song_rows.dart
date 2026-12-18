// Bez Fluttera: wiersze bazy liczy generator śpiewnika
// (`tool/published_songs.dart`) i baza piosenek własnych. Czyta je z powrotem
// `song_from_rows.dart` (tylko dla bazy śpiewnika).

import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:harcapp_core/values/people/email.dart';

import '../contributor_data.dart';
import '../song.dart';
import '../song_search_fields.dart';
import '../song_text.dart';
import 'song_search_index.dart';
import 'songs_schema.dart';

typedef SongRows = ({
  SongsCompanion song,
  SongIndexCompanion index,
  List<SongPartsCompanion> parts,
  List<SongContributorsCompanion> contributors,
  List<SongSearchRow> search,
});

/// Wiersze bazy z piosenki: kolumna na pole, części i osoby osobno, plus
/// wartości wyliczone ([SongIndex], [songSearchRows]); czyta je
/// `songsFromRows`. [position] — miejsce w puli. Adres osoby dodającej jest
/// ujednolicony ([normalizedEmail]; pusty = brak) — po nim szuka się osób
/// z rejestru (`searchSongIndex`). Ze stratą — zob. `songs_schema.dart`.
SongRows songRows(Song song, {required int position}){
  final Song(:header, :content) = song;
  final String id = header.id;
  final ContributorData? contributorData = content.contributorData;
  final SongBody body = content.body;
  return (
    song: SongsCompanion.insert(
      id: id,
      title: header.title,
      hidTitles: jsonEncode(content.hidTitles),
      authors: jsonEncode(content.authors),
      composers: jsonEncode(content.composers),
      performers: jsonEncode(header.performers),
      tags: jsonEncode(header.tags),
      origins: jsonEncode([for(final origin in content.origins) origin.toJsonMap()]),
      releaseDate: Value(content.releaseDate?.toIso8601String()),
      showRelDateMonth: content.showRelDateMonth,
      showRelDateDay: content.showRelDateDay,
      ytVideoId: Value(header.youtubeVideoId),
      contributorEmail: Value(contributorData?.email),
      contributionDate: Value(contributorData?.contributionDate.toIso8601String()),
      contributionRulesVersion: Value(contributorData?.acceptedRulesVersion),
    ),
    index: SongIndexCompanion.insert(
      songId: id,
      position: position,
      hasChords: content.hasChords,
    ),
    parts: [
      for(final (i, (kind, part)) in [
        if(body.refren case final refren?) (SongPartKind.refren, refren),
        for(final part in body.parts)
          (part is SongStanza? SongPartKind.verse: SongPartKind.refrenRepeat, part),
      ].indexed)
        switch(part){
          // Strofa `inline`: tekst z chwytami w `text`, kolumna chwytów
          // pusta — wylicza się ją z tekstu (format piosenki: `SongFormats`
          // w bazie śpiewnika).
          SongStanza(:final inline?, :final shift) => SongPartsCompanion.insert(
            songId: id, position: i, kind: kind,
            partText: Value(inline.encode()), chords: const Value(''), shift: Value(shift),
          ),
          SongStanza(:final text, :final chords, :final shift) => SongPartsCompanion.insert(
            songId: id, position: i, kind: kind,
            partText: Value(text), chords: Value(chords), shift: Value(shift),
          ),
          SongRefrenRepeat(:final times) => SongPartsCompanion.insert(
            songId: id, position: i, kind: kind, times: Value(times),
          ),
        },
    ],
    contributors: [
      for(final (i, ref) in content.contribRefs.indexed)
        SongContributorsCompanion.insert(
          songId: id,
          position: i,
          emailRef: Value(switch(ref.emailRef){
            final email? when normalizedEmail(email).isNotEmpty => normalizedEmail(email),
            _ => null,
          }),
          userKeyRef: Value(ref.userKeyRef),
          // Osoba tak, jak w mapie piosenki — czyta ją z powrotem ten sam
          // parser (`ContributorRef.fromApiRespMap`).
          person: Value(switch(ref.person){
            final person? => jsonEncode(person.toApiJsonMap()),
            null => null,
          }),
        ),
    ],
    search: songSearchRows(id, SongSearchFields.of(song)),
  );
}

/// Wstawia [rows] w [batch] (wszystkie tabele piosenki).
void insertSongRows(Batch batch, SongTables tables, Iterable<SongRows> rows){
  batch.insertAll(tables.songs, [for(final r in rows) r.song]);
  batch.insertAll(tables.songIndex, [for(final r in rows) r.index]);
  batch.insertAll(tables.songParts, [for(final r in rows) ...r.parts]);
  batch.insertAll(tables.songContributors, [for(final r in rows) ...r.contributors]);
  insertSongSearchRows(batch, [for(final r in rows) ...r.search]);
}

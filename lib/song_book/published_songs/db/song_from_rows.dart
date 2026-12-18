// Bez Fluttera: składanie piosenek z wierszy bazy — odwrotność
// `db/song_rows.dart` (wiersze → [Song]), bez zapytań.
//
// Ze stratą (zob. `songs_schema.dart`), więc tylko dla bazy śpiewnika
// ([PublishedSongsDb]); prawdą piosenek własnych jest ich JSON.

import 'dart:convert';

import 'package:harcapp_core/values/people/contributor_ref.dart';

import '../../contributor_data.dart';
import '../../song.dart';
import '../../song_origin.dart';
import '../../song_text.dart';
import '../../db/row_decoding.dart';
import '../../db/songs_schema.dart';
import 'song_formats.dart';

/// Osoby dodające z wierszy `song_contributors`, w kolejności [contributors]:
/// id piosenki → osoby. Zepsuta osoba — [FormatException] z id piosenki.
Map<String, List<ContributorRef>> contributorRefsFromRows(Iterable<SongContributorRow> contributors){
  final Map<String, List<ContributorRef>> refs = {};
  for(final contributor in contributors)
    (refs[contributor.songId] ??= []).add(decodingSong(contributor.songId, () => _contributorRefFromRow(contributor)));
  return refs;
}

/// Piosenki z wierszy bazy, w kolejności [songs]; części i osoby dodające
/// po `position`, format z [formats]. Zepsuta piosenka (np. powtórzenie
/// refrenu bez refrenu, kolumny niezgodne z rodzajem części, brak albo
/// nieznany format, zły zapis chwytów w tekście) — [FormatException] z jej id.
List<Song> songsFromRows(
  Iterable<SongRow> songs,
  Iterable<SongPartRow> parts,
  Iterable<SongContributorRow> contributors,
  Iterable<SongFormatRow> formats,
){
  final Map<String, List<SongPartRow>> partsBySong = {};
  for(final part in parts) (partsBySong[part.songId] ??= []).add(part);
  final Map<String, List<SongContributorRow>> contributorsBySong = {};
  for(final contributor in contributors) (contributorsBySong[contributor.songId] ??= []).add(contributor);
  final Map<String, SongFormatRow> formatBySong = {for(final format in formats) format.songId: format};
  return [
    for(final song in songs)
      decodingSong(song.id, () => _songFromRow(
        song,
        partsBySong[song.id] ?? const [],
        contributorsBySong[song.id] ?? const [],
        switch(formatBySong[song.id]){
          final row? => songFormatOfRow(row),
          null => throw const FormatException('SongFormatRow: piosenka bez formatu'),
        },
      )),
  ];
}

Song _songFromRow(SongRow song, List<SongPartRow> parts, List<SongContributorRow> contributors, SongFormat format){
  final SongContent content = SongContent(
    _bodyFromRows(parts, format),
    hidTitles: jsonStrings(song.hidTitles),
    origins: SongOrigin.listFromJson(jsonDecode(song.origins)),
    authors: jsonStrings(song.authors),
    composers: jsonStrings(song.composers),
    releaseDate: switch(song.releaseDate){
      final date? => DateTime.parse(date),
      null => null,
    },
    showRelDateMonth: song.showRelDateMonth,
    showRelDateDay: song.showRelDateDay,
    contribRefs: [for(final row in contributors) _contributorRefFromRow(row)],
    contributorData: switch((song.contributorEmail, song.contributionDate, song.contributionRulesVersion)){
      (null, null, null) => null,
      (final email?, final date?, final rulesVersion?) => ContributorData(
        email: email,
        contributionDate: DateTime.parse(date),
        acceptedRulesVersion: rulesVersion,
      ),
      _ => throw const FormatException('ContributorData: dane osoby dodającej niepełne'),
    },
  );
  return Song(
    id: song.id,
    title: song.title,
    performers: jsonStrings(song.performers),
    tags: jsonStrings(song.tags),
    youtubeVideoId: song.ytVideoId,
    content: content,
  );
}

/// Tekst piosenki w formacie [format] z wierszy `song_parts` (po
/// `position`). W formacie [SongFormat.inline] kolumna `text` niesie tekst
/// z chwytami, a `chords`
/// są puste (`songRows`). Powtórzenie refrenu bez refrenu odrzuca dopiero
/// `songPartsOf` — jedna reguła dla bazy i mapy piosenki.
SongBody _bodyFromRows(List<SongPartRow> rows, SongFormat format){
  SongStanza? refren;
  final List<SongBodyPart> parts = [];
  for(final row in rows){
    switch(row){
      case SongPartRow(kind: SongPartKind.refrenRepeat, :final times?, partText: null, chords: null, shift: null):
        parts.add(SongRefrenRepeat(times));
      case SongPartRow(kind: SongPartKind.refren || SongPartKind.verse, :final partText?, :final chords?, :final shift?, times: null):
        final SongStanza stanza = switch(format){
          SongFormat.column => SongStanza(partText, chords, shift: shift),
          SongFormat.inline when chords.isEmpty => SongStanza.inline(InlineText.parse(partText), shift: shift),
          SongFormat.inline => throw FormatException('SongPartRow ${row.position}: chwyty obok tekstu w części piosenki w formacie inline'),
        };
        if(row.kind == SongPartKind.verse) parts.add(stanza);
        else if(refren == null) refren = stanza;
        else throw FormatException('SongPartRow: drugi refren (część ${row.position})');
      default:
        throw FormatException('SongPartRow ${row.position}: kolumny niezgodne z rodzajem „${row.kind.name}”');
    }
  }
  return SongBody(format: format, refren: refren, parts: parts);
}

/// Osoba dodająca z wiersza `song_contributors`.
ContributorRef _contributorRefFromRow(SongContributorRow row) => ContributorRef.fromApiRespMap({
  if(row.person case final person?)
    ContributorRef.PARAM_PERSON: switch(jsonDecode(person)){
      final Map<String, dynamic> map => map,
      final other => throw FormatException('ContributorRef: osoba dodająca to nie mapa: $other'),
    },
  ContributorRef.PARAM_EMAIL_REF: row.emailRef,
  ContributorRef.PARAM_USER_KEY_REF: row.userKeyRef,
});


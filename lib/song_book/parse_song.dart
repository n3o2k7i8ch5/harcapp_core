// Bez Fluttera: z tego liczy wiersze bazy także generator śpiewnika.

import 'package:harcapp_core/values/people/contributor_ref.dart';

import 'song_content.dart';
import 'song_header.dart';
import 'song_map_keys.dart';
import 'song_text.dart';

export 'song_content.dart';
export 'song_header.dart';

/// Piosenka jako niezmienna para: nagłówek i treść — z parsera ([parseSong])
/// albo z bieżącego stanu edytora (`SongRaw.parsed`).
typedef ParsedSong = ({SongHeader header, SongContent content});

/// Piosenka z mapy (jak w `.hrcpsng`): nagłówek i treść, tekst liczony raz.
/// Jedyne wejście „mapa → piosenka” — spis, strona, edytor i generator bazy
/// zgadzają się, co jest piosenką. Bez tytułu albo z zepsutą treścią — błąd;
/// śmieci w listach napisów (np. `null`) wypadają, puste tagi też. Stare
/// klucze zamienia wcześniej `upgradeLegacySongMap` — tu ich nie ma. Pula
/// wynika z [id].
ParsedSong parseSong(String id, Map map){
  final SongContent content = SongContent.fromSongMap(map);
  final SongHeader header = SongHeader(
    id: id,
    title: map[SongKeys.PARAM_TITLE] as String,
    performers: songStrings(map[SongKeys.PARAM_PERFORMERS]),
    tags: songStrings(map[SongKeys.PARAM_TAGS])..removeWhere((tag) => tag.isEmpty),
    youtubeVideoId: map[SongKeys.PARAM_YT_VIDEO_ID] as String?,
    hasChords: content.hasChords,
  );
  return (header: header, content: content);
}

/// Mapa piosenki (jak w `.hrcpsng`, bez id) — odwrotność [parseSong]:
/// `parseSong(id, songToMap(parseSong(id, map)))` daje tę samą piosenkę.
/// Jedyny zapis piosenki do formatu wymiany: kod piosenki ze śpiewnika
/// składa się z tego, a nie z kopii w bazie. Kolejność kluczy jak w YAML-ach
/// śpiewnika.
Map<String, Object?> songToMap(ParsedSong song){
  final (:header, :content) = song;
  final SongBody body = content.body;
  return {
    SongKeys.PARAM_TITLE: header.title,
    SongKeys.PARAM_HID_TITLES: content.hidTitles,
    if(content.origins.isNotEmpty)
      SongKeys.PARAM_ORIGINS: [for(final origin in content.origins) origin.toJsonMap()],
    SongKeys.PARAM_TEXT_AUTHORS: content.authors,
    SongKeys.PARAM_COMPOSERS: content.composers,
    SongKeys.PARAM_PERFORMERS: header.performers,
    SongKeys.PARAM_REL_DATE: content.releaseDate?.toIso8601String(),
    SongKeys.PARAM_SHOW_REL_DATE_MONTH: content.showRelDateMonth,
    SongKeys.PARAM_SHOW_REL_DATE_DAY: content.showRelDateDay,
    SongKeys.PARAM_YT_VIDEO_ID: header.youtubeVideoId,
    SongKeys.PARAM_CONTRIB_REFS: [for(final ref in content.contribRefs) _contribRefMap(ref)],
    SongKeys.PARAM_CONTRIBUTOR_DATA: content.contributorData?.toJsonMap(),
    SongKeys.PARAM_TAGS: header.tags,
    if(body.refren case final refren?)
      SongKeys.PARAM_REFREN: _stanzaMap(refren),
    SongKeys.PARAM_PARTS: [
      for(final SongBodyPart part in body.parts)
        switch(part){
          SongStanza() => _stanzaMap(part),
          SongRefrenRepeat(:final times) => {SongKeys.PARAM_PART_REFREN: times},
        },
    ],
  };
}

Map<String, Object?> _stanzaMap(SongStanza stanza) => {
  SongKeys.PARAM_PART_TEXT: stanza.text,
  SongKeys.PARAM_PART_CHORDS: stanza.chords,
  SongKeys.PARAM_PART_SHIFT: stanza.shift,
};

/// Osoba dodająca tak, jak ją zapisano — bez [ContributorRef.toApiJsonMap],
/// który poprawia adres: zapis ma oddać piosenkę bez zmian.
Map<String, Object?> _contribRefMap(ContributorRef ref) => {
  // `Map<String, …>`, bo tylko taką osobę czyta `ContributorRef.fromApiRespMap`.
  if(ref.person case final person?)
    ContributorRef.PARAM_PERSON: Map<String, Object?>.from(person.toApiJsonMap()),
  ContributorRef.PARAM_EMAIL_REF: ref.emailRef,
  ContributorRef.PARAM_USER_KEY_REF: ref.userKeyRef,
};

// Bez Fluttera: z tego liczy wiersze bazy także generator śpiewnika.

import 'dart:convert';

import 'package:harcapp_core/values/people/contributor_ref.dart';

import 'legacy_song_map.dart';
import 'song_content.dart';
import 'song_header.dart';
import 'song_map_keys.dart';
import 'song_text.dart';

export 'song_content.dart';
export 'song_header.dart';

/// Pełna, niezmienna piosenka: nagłówek ([SongHeader], to, co pokazuje spis)
/// i treść ([SongContent]). Pula wynika z [id]. Nagłówek składa konstruktor,
/// więc zawsze zgadza się z treścią (np. [SongHeader.hasChords]).
///
/// Zapis piosenki ma jeden kodek: [Song.fromMap] i [toMap] (YAML śpiewnika,
/// plik `.hrcpsng`, mejl). Tam, gdzie czytają go też starsze apki (kod QR,
/// synchronizacja piosenek własnych) — [toLegacyMap], w formacie
/// [SongFormat.column]. Spis, strona, edytor i generator bazy zgadzają się
/// więc, co jest piosenką.
class Song{

  final SongHeader header;
  final SongContent content;

  Song({
    required String id,
    required String title,
    List<String> performers = const [],
    List<String> tags = const [],
    String? youtubeVideoId,
    required this.content,
  }): header = SongHeader(
    id: id,
    title: title,
    performers: performers,
    tags: tags,
    youtubeVideoId: youtubeVideoId,
    hasChords: content.hasChords,
  );

  String get id => header.id;
  SongPool get pool => header.pool;

  /// Piosenka z mapy (jak w `.hrcpsng`, bez id). Stare formaty zamienia na
  /// wejściu ([upgradeLegacySongMap]) — dalej nikt ich nie obsługuje. Bez
  /// tytułu albo z zepsutą treścią — błąd; śmieci w listach napisów (np.
  /// `null`) wypadają, puste tagi też. Tekst liczony raz.
  factory Song.fromMap(String id, Map map){
    map = upgradeLegacySongMap(map);
    // Najpierw treść: zepsuta zgłasza się przed brakiem tytułu.
    final SongContent content = SongContent.fromSongMap(map);
    return Song(
      id: id,
      title: map[SongKeys.PARAM_TITLE] as String,
      performers: songStrings(map[SongKeys.PARAM_PERFORMERS]),
      tags: songStrings(map[SongKeys.PARAM_TAGS])..removeWhere((tag) => tag.isEmpty),
      youtubeVideoId: map[SongKeys.PARAM_YT_VIDEO_ID] as String?,
      content: content,
    );
  }

  /// Mapa piosenki (jak w `.hrcpsng`, bez id) — odwrotność [Song.fromMap]:
  /// `Song.fromMap(id, song.toMap())` to ta sama piosenka ([sameAs]). Jedyny
  /// zapis piosenki do formatu wymiany: JSON piosenki ze śpiewnika składa się
  /// z tego, a nie z kopii w bazie. Kolejność kluczy jak w YAML-ach
  /// śpiewnika; klucze, których nie trzeba (pochodzenie, refren, pierwowzór),
  /// tylko gdy są. Format zawsze — w nim YAML-e i `.hrcpsng`; do tych, którzy
  /// czytają zapis starych apek, idzie [toLegacyMap].
  Map<String, Object?> toMap(){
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
      if(content.basedOnSongId case final basedOnSongId?)
        SongKeys.PARAM_BASED_ON_SONG_ID: basedOnSongId,
      SongKeys.PARAM_FORMAT: body.format.toMap(),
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

  /// Mapa piosenki w zapisie sprzed formatów: [asColumn] bez pola `format`
  /// ([SongBody.fromSongMap] czyta brak jako [SongFormat.column]). Dla tego, co
  /// czytają też starsze apki: JSON piosenek własnych (synchronizacja) i kod QR.
  Map<String, Object?> toLegacyMap() => asColumn.toMap()..remove(SongKeys.PARAM_FORMAT);

  /// Ta piosenka w formacie [SongFormat.column] ([SongBody.asColumn]) — dla
  /// tych, którzy innego nie znają: edytor, piosenki własne, zapis starych
  /// apek ([toLegacyMap]). W tym formacie — ta sama piosenka.
  Song get asColumn => content.body.format == SongFormat.column? this: Song(
    id: header.id,
    title: header.title,
    performers: header.performers,
    tags: header.tags,
    youtubeVideoId: header.youtubeVideoId,
    content: content.withBody(content.body.asColumn),
  );

  /// Ta sama treść, co [other]: wszystko, co niesie zapis piosenki ([toMap]).
  /// Id nie porównuje. Dla synchronizacji i sprawdzania zapisów — porównanie
  /// JSON-ów jako napisów myli się na kolejności kluczy i starych formatach.
  bool sameAs(Song other) => identical(this, other) || jsonEncode(toMap()) == jsonEncode(other.toMap());

}

Map<String, Object?> _stanzaMap(SongStanza stanza) => {
  if(stanza.inline case final inline?)
    SongKeys.PARAM_PART_TEXT: inline.encode()
  else ...{
    SongKeys.PARAM_PART_TEXT: stanza.text,
    SongKeys.PARAM_PART_CHORDS: stanza.chords,
  },
  SongKeys.PARAM_PART_SHIFT: stanza.shift,
};

/// Osoba dodająca tak, jak ją zapisano — bez [ContributorRef.toApiJsonMap],
/// który poprawia adres: zapis ma oddać piosenkę bez zmian.
Map<String, Object?> _contribRefMap(ContributorRef ref) => {
  // Typowana mapa, bo `ContributorRef.fromApiRespMap` czyta tylko takie osoby.
  if(ref.person case final person?)
    ContributorRef.PARAM_PERSON: Map<String, Object?>.from(person.toApiJsonMap()),
  ContributorRef.PARAM_EMAIL_REF: ref.emailRef,
  ContributorRef.PARAM_USER_KEY_REF: ref.userKeyRef,
};

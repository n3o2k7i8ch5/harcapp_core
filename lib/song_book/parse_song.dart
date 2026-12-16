// Bez Fluttera: z tego liczy wiersze bazy także generator śpiewnika.

import 'song_content.dart';
import 'song_header.dart';
import 'song_map_keys.dart';

export 'song_content.dart';
export 'song_header.dart';

/// Piosenka jako niezmienna para: nagłówek i treść — z parsera ([parseSong])
/// albo z bieżącego stanu edytora (`SongRaw.parsed`).
typedef ParsedSong = ({SongHeader header, SongContent content});

/// Piosenka z mapy (jak w `.hrcpsng`): nagłówek i treść, tekst liczony raz.
/// Jedyne wejście „mapa → piosenka” — spis, strona, edytor i generator bazy
/// zgadzają się, co jest piosenką. Bez tytułu albo z zepsutą treścią — błąd;
/// śmieci w listach napisów (np. `null`) wypadają, puste tagi też. Stare
/// klucze zamienia wcześniej `upgradeLegacySongMap` — tu ich nie ma.
ParsedSong parseSong(String id, SongPool pool, Map map){
  final SongContent content = SongContent.fromSongMap(map);
  final SongHeader header = SongHeader(
    id: id,
    pool: pool,
    title: map[SongKeys.PARAM_TITLE] as String,
    performers: songStrings(map[SongKeys.PARAM_PERFORMERS]),
    tags: songStrings(map[SongKeys.PARAM_TAGS])..removeWhere((tag) => tag.isEmpty),
    youtubeVideoId: map[SongKeys.PARAM_YT_VIDEO_ID] as String?,
    hasChords: content.hasChords,
  );
  return (header: header, content: content);
}

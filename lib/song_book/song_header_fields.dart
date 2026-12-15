// Bez Fluttera: z tego liczy kolumny nagłówka także generator śpiewnika.

import 'song_map_keys.dart';
import 'song_text.dart';

/// Pola nagłówka piosenki z jej mapy — to, co pokazuje spis.
typedef SongHeaderFields = ({
  String title,
  List<String> performers,
  List<String> tags,
  String? ytVideoId,
  bool hasChords,
});

/// Pola nagłówka z mapy piosenki (jak w `.hrcpsng`). Jedna reguła dla
/// generatora bazy i `SongHeader.fromSongMap`. Bez tytułu — błąd; śmieci
/// w listach napisów wypadają, puste tagi też. Starego `yt_link` tu nie
/// ma — zamienia go dopiero `SongHeader.fromSongMap` (potrzebny Flutter).
///
/// [hasChords] — gdy wołający już zna tekst; inaczej liczone tutaj.
SongHeaderFields songHeaderFieldsOf(Map map, {bool? hasChords}) => (
  title: map[SongKeys.PARAM_TITLE] as String,
  performers: songStrings(map[SongKeys.PARAM_PERFORMERS]),
  tags: songStrings(map[SongKeys.PARAM_TAGS])..removeWhere((tag) => tag.isEmpty),
  ytVideoId: map[SongKeys.PARAM_YT_VIDEO_ID] as String?,
  hasChords: hasChords ?? SongText.fromSongMap(map).hasChords,
);

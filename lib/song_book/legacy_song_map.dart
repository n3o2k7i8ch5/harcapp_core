// Bez Fluttera: z tego korzysta też generator śpiewnika.

import 'song_map_keys.dart';
import 'youtube_video_id.dart';

/// Cały link do filmu zamiast [SongKeys.PARAM_YT_VIDEO_ID] — tak zapisywała
/// piosenki stara apka. Poza [upgradeLegacySongMap] nikt tego klucza nie zna.
const String _legacyYtLinkKey = 'yt_link';

/// Mapa piosenki w obecnym formacie: stare klucze zamienione na nowe. Woła to
/// kodek piosenki (`Song.fromMap`) — każda piosenka z zewnątrz (plik, kod QR,
/// synchronizacja, edytor) przez niego przechodzi — i odczyt YAML-i
/// śpiewnika. Dalej nikt starych kluczy nie obsługuje. Zwraca tę samą mapę,
/// gdy nie ma czego zmieniać.
Map upgradeLegacySongMap(Map map){
  if(!map.containsKey(_legacyYtLinkKey)) return map;
  final Map upgraded = Map.of(map);
  final String? videoId = youtubeVideoIdFromLink(upgraded.remove(_legacyYtLinkKey) as String?);
  if(upgraded[SongKeys.PARAM_YT_VIDEO_ID] == null && videoId != null)
    upgraded[SongKeys.PARAM_YT_VIDEO_ID] = videoId;
  return upgraded;
}

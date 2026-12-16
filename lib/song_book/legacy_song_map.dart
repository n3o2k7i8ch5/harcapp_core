// Bez Fluttera: z tego korzysta też generator śpiewnika.

import 'dart:convert';

import 'song_map_keys.dart';
import 'youtube_video_id.dart';

/// Cały link do filmu zamiast [SongKeys.PARAM_YT_VIDEO_ID] — tak zapisywała
/// piosenki stara apka. Poza [upgradeLegacySongMap] nikt tego klucza nie zna.
const String _legacyYtLinkKey = 'yt_link';

/// Mapa piosenki w obecnym formacie: stare klucze zamienione na nowe. Woła się
/// to tam, gdzie piosenka wchodzi z zewnątrz (plik i zapis własnych piosenek,
/// edytor, kod QR, generator bazy) — dalej nikt starych kluczy nie obsługuje.
/// Zwraca tę samą mapę, gdy nie ma czego zmieniać.
Map upgradeLegacySongMap(Map map){
  if(!map.containsKey(_legacyYtLinkKey)) return map;
  final Map upgraded = Map.of(map);
  final String? videoId = youtubeVideoIdFromLink(upgraded.remove(_legacyYtLinkKey) as String?);
  if(upgraded[SongKeys.PARAM_YT_VIDEO_ID] == null && videoId != null)
    upgraded[SongKeys.PARAM_YT_VIDEO_ID] = videoId;
  return upgraded;
}

/// [upgradeLegacySongMap] na kodzie piosenki (JSON). Zwraca ten sam kod, gdy
/// nie ma czego zmieniać.
String upgradeLegacySongCode(String code){
  final Map map = jsonDecode(code) as Map;
  final Map upgraded = upgradeLegacySongMap(map);
  return identical(upgraded, map)? code: jsonEncode(upgraded);
}

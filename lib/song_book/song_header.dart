// Bez Fluttera: nagłówki (kolumny bazy) liczy też generator śpiewnika.

import 'song_pool.dart';
import 'youtube_video_id.dart';

export 'song_pool.dart';

/// Nagłówek piosenki: to, co pokazuje spis, bez tekstu i chwytów. Nagłówki
/// całego śpiewnika [SongRepository] trzyma w pamięci — wystarcza do listy,
/// sortowania, filtrów i odtwarzania. Resztę (autorzy, pochodzenie, słowa…)
/// niesie `SongContent`, czytana osobno. Z mapy piosenki — `parseSong`.
class SongHeader{

  final String id;
  final String title;
  final List<String> performers;
  final List<String> tags;
  final String? youtubeVideoId;
  final bool hasChords;

  SongHeader({
    required this.id,
    required this.title,
    this.performers = const [],
    this.tags = const [],
    this.youtubeVideoId,
    this.hasChords = false,
  });

  /// Pula z przedrostka id — nigdzie nie zapisana osobno.
  SongPool get pool => SongPool.ofId(id);

  bool get isOwn => pool.isOwn;
  bool get isOfficial => pool.isOfficial;
  bool get isHidden => pool.isHidden;

  String get performersStr => performers.join(', ');

  String? get youtubeUrl => youtubeUrlOf(youtubeVideoId);

}

import 'song_header_fields.dart';
import 'song_ids.dart';
import 'song_map_keys.dart';
import 'song_pool.dart';
import 'youtube_video_id.dart';

export 'song_pool.dart';

/// Nagłówek piosenki: to, co pokazuje spis, bez tekstu i chwytów. Nagłówki
/// całego śpiewnika [SongRepository] trzyma w pamięci — wystarcza do listy,
/// sortowania, filtrów i odtwarzania. Resztę (autorzy, pochodzenie, słowa…)
/// niesie `SongContent`, czytana osobno.
class SongHeader{

  final String id;
  final SongPool pool;
  final String title;
  final List<String> performers;
  final List<String> tags;
  final String? youtubeVideoId;
  final bool hasChords;

  SongHeader({
    required this.id,
    required this.pool,
    required this.title,
    this.performers = const [],
    this.tags = const [],
    this.youtubeVideoId,
    this.hasChords = false,
  });

  bool get isOwn => pool == SongPool.own;
  bool get isOfficial => pool == SongPool.official;
  bool get isHidden => pool == SongPool.hidden;

  String get performersStr => performers.join(', ');

  String? get youtubeUrl => youtubeUrlOf(youtubeVideoId);

  String generateFileName({required bool withPerformer}) =>
      songFileName(title, performers, withPerformer: withPerformer);

  /// Nagłówek z mapy piosenki w formacie `.hrcpsng`. Bez tytułu — błąd;
  /// reszta pól ma wartości domyślne, a śmieci w listach napisów (np. `null`)
  /// wypadają — jak w generatorze bazy ([songHeaderFieldsOf]). Nie sprawdza
  /// reszty piosenki; to robi `SongContent.fromSongMap`.
  ///
  /// [hasChords] — gdy wołający już zna treść; inaczej liczone tutaj.
  static SongHeader fromSongMap(String id, SongPool pool, Map map, {bool? hasChords}){
    final SongHeaderFields fields = songHeaderFieldsOf(map, hasChords: hasChords);
    return SongHeader(
      id: id,
      pool: pool,
      title: fields.title,
      performers: fields.performers,
      youtubeVideoId: fields.ytVideoId??youtubeVideoIdFromLink(map[SongKeys.PARAM_YT_LINK]),
      tags: fields.tags,
      hasChords: fields.hasChords,
    );
  }

}

import 'package:harcapp_core/values/people/contributor_ref.dart';

import 'song_content.dart';
import 'song_core.dart';
import 'song_map_keys.dart';
import 'song_origin.dart';
import 'song_pool.dart';
import 'youtube_video_id.dart';

/// Nagłówek piosenki: metadane bez tekstu i chwytów. Nagłówki całego śpiewnika
/// [SongRepository] trzyma w pamięci — wystarcza do listy, sortowania,
/// filtrów i szukania po tytule czy autorach. Treść czyta się osobno.
class SongHeader extends SongMeta{

  // tmp: zbędne, gdy szukanie i filtry przejdą do bazy, a otwarta piosenka
  // weźmie resztę z treści. Zostaje to, co pokazuje lista.
  @override final String id;
  @override final SongPool pool;
  @override final String title;
  @override final List<String> hidTitles; // tmp
  @override final List<SongOrigin> origins; // tmp
  @override final List<String> authors; // tmp
  @override final List<String> composers; // tmp
  @override final List<String> performers;
  @override final DateTime? releaseDate; // tmp
  @override final bool showRelDateMonth; // tmp
  @override final bool showRelDateDay; // tmp
  @override final List<ContributorRef> contribRefs; // tmp
  @override final ContributorData? contributorData; // tmp
  @override final String? youtubeVideoId; // tmp
  @override final List<String> tags;
  @override final bool hasChords; // tmp

  SongHeader({
    required this.id,
    required this.pool,
    required this.title,
    this.hidTitles = const [],
    this.origins = const [],
    this.authors = const [],
    this.composers = const [],
    this.performers = const [],
    this.releaseDate,
    this.showRelDateMonth = true,
    this.showRelDateDay = true,
    this.contribRefs = const [],
    this.contributorData,
    this.youtubeVideoId,
    this.tags = const [],
    this.hasChords = false,
  });

  /// Nagłówek z mapy piosenki w formacie `.hrcpsng`. Bez tytułu — błąd;
  /// reszta pól ma wartości domyślne, a śmieci w listach napisów (np. `null`)
  /// wypadają. Metadane treści czyta [SongContent.fromSongMap] — ta sama
  /// reguła, co dla otwartej piosenki i edytora (`SongRaw.fromApiRespMap`).
  ///
  /// [hasChords] — gdy wołający już zna treść; inaczej liczone tutaj.
  static SongHeader fromSongMap(String id, SongPool pool, Map map, {bool? hasChords}){
    final SongContent content = SongContent.fromSongMap(map);
    return SongHeader(
      id: id,
      pool: pool,
      title: map[SongKeys.PARAM_TITLE] as String,
      hidTitles: content.hidTitles,
      origins: content.origins,
      authors: content.authors,
      composers: content.composers,
      performers: songStrings(map[SongKeys.PARAM_PERFORMERS]),
      releaseDate: content.releaseDate,
      showRelDateMonth: content.showRelDateMonth,
      showRelDateDay: content.showRelDateDay,
      contribRefs: content.contribRefs,
      contributorData: content.contributorData,
      youtubeVideoId: map[SongKeys.PARAM_YT_VIDEO_ID]??youtubeVideoIdFromLink(map[SongKeys.PARAM_YT_LINK]),
      tags: songStrings(map[SongKeys.PARAM_TAGS])..removeWhere((tag) => tag.isEmpty),
      hasChords: hasChords??content.hasChords,
    );
  }

}

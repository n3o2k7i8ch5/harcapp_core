import 'package:harcapp_core/values/people/contributor_ref.dart';

import '../song_core.dart';
import '../song_origin.dart';
import '../song_text.dart';
import '../youtube_video_id.dart';

/// Pula, do której należy piosenka.
enum SongPool{
  /// Oficjalne piosenki śpiewnika (`o!_…`).
  official,
  /// Niejawne (`oc!_…`) — widoczne dopiero po odblokowaniu.
  conf,
  /// Własne piosenki użytkownika, zapisane na jego urządzeniu.
  own;

  /// Pula po przedrostku id: `o!_` — oficjalna, `oc!_` — niejawna, reszta
  /// to piosenki własne.
  static SongPool ofId(String id) =>
      id.startsWith('oc!_')? conf:
      id.startsWith('o!_')? official:
      own;
}

/// Nagłówek piosenki: metadane bez tekstu i chwytów. Nagłówki całego śpiewnika
/// [SongRepository] trzyma w pamięci — wystarcza do listy, sortowania,
/// filtrów i szukania po tytule czy autorach. Treść czyta się osobno.
class SongHeader extends SongMeta{

  // tmp: zbędne, gdy szukanie i filtry przejdą do bazy, a otwarta piosenka
  // weźmie resztę z treści. Zostaje to, co pokazuje lista.
  @override final String id;
  final SongPool pool;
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

  @override
  bool get isOwn => pool == SongPool.own;

  /// Opis z mapy piosenki w formacie `.hrcpsng`. Jedyne miejsce, które
  /// czyta metadane piosenki — korzysta z niego też edytor
  /// (`SongRaw.fromApiRespMap`), więc spis i edytor zgadzają się, co jest
  /// piosenką. Bez tytułu — błąd; reszta pól ma wartości domyślne, a śmieci
  /// w listach napisów (np. `null`) wypadają.
  ///
  /// [hasChords] — gdy wołający już zna treść ([songContentOf]); inaczej
  /// liczone tutaj.
  static SongHeader fromSongMap(String id, SongPool pool, Map map, {bool? hasChords}) => SongHeader(
    id: id,
    pool: pool,
    title: map[SongCore.PARAM_TITLE] as String,
    hidTitles: _strings(map[SongCore.PARAM_HID_TITLES]),
    origins: SongOrigin.listFromJson(map[SongCore.PARAM_ORIGINS]),
    authors: _strings(map[SongCore.PARAM_TEXT_AUTHORS]),
    composers: _strings(map[SongCore.PARAM_COMPOSERS]),
    performers: _strings(map[SongCore.PARAM_PERFORMERS]),
    releaseDate: DateTime.tryParse(map[SongCore.PARAM_REL_DATE]??''),
    showRelDateMonth: map[SongCore.PARAM_SHOW_REL_DATE_MONTH]??true,
    showRelDateDay: map[SongCore.PARAM_SHOW_REL_DATE_DAY]??true,
    contribRefs: ((map[SongCore.PARAM_CONTRIB_REFS]??[]) as List)
        .map<ContributorRef>((ref) => ContributorRef.fromApiRespMap(ref)).toList(),
    contributorData: map[SongCore.PARAM_CONTRIBUTOR_DATA]==null?
      null:
      ContributorData.fromJsonMap(map[SongCore.PARAM_CONTRIBUTOR_DATA]),
    youtubeVideoId: map[SongCore.PARAM_YT_VIDEO_ID]??youtubeVideoIdFromLink(map[SongCore.PARAM_YT_LINK]),
    tags: _strings(map[SongCore.PARAM_TAGS])..removeWhere((tag) => tag.isEmpty),
    hasChords: hasChords??songContentOf(map).hasChords,
  );

  /// Lista napisów odporna na śmieci w danych: `null` i wpisy innego typu
  /// wypadają (`performers: [null]` przychodzi z najstarszej wersji apki).
  static List<String> _strings(Object? list) => [
    if(list is List)
      for(final item in list)
        if(item is String) item
  ];

}

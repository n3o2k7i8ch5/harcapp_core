import 'package:harcapp_core/values/people/contributor_ref.dart';

import '../song_core.dart';
import '../song_origin.dart';
import '../song_text.dart';

/// Pula, do której należy piosenka.
enum SongPool{
  /// Oficjalne piosenki śpiewnika (`o!_…`).
  official,
  /// Niejawne (`oc!_…`) — widoczne dopiero po odblokowaniu.
  conf,
  /// Własne piosenki użytkownika, zapisane na jego urządzeniu.
  own,
}

/// Lekki opis piosenki: metadane bez tekstu i chwytów. Spis tych opisów
/// [SongRepository] trzyma w pamięci — wystarcza do listy, sortowania,
/// filtrów i szukania po tytule czy autorach. Treść czyta się osobno.
class SongSummary extends SongMeta{

  static const String defTitle = '_#NO_TITLE';

  @override final String id;
  final SongPool pool;
  @override final String title;
  @override final List<String> hidTitles;
  @override final List<SongOrigin> origins;
  @override final List<String> authors;
  @override final List<String> composers;
  @override final List<String> performers;
  @override final DateTime? releaseDate;
  @override final bool showRelDateMonth;
  @override final bool showRelDateDay;
  @override final List<ContributorRef> contribRefs;
  @override final ContributorData? contributorData;
  @override final String? youtubeVideoId;
  @override final List<String> tags;
  @override final bool hasChords;

  SongSummary({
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

  /// Opis z mapy piosenki w formacie `.hrcpsng`. Pobłażliwy jak apka:
  /// brakujące pola dostają wartości domyślne zamiast błędu.
  static SongSummary fromSongMap(String id, SongPool pool, Map map) => SongSummary(
    id: id,
    pool: pool,
    title: map[SongCore.PARAM_TITLE]??defTitle,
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
    youtubeVideoId: map[SongCore.PARAM_YT_VIDEO_ID],
    tags: _strings(map[SongCore.PARAM_TAGS])..removeWhere((tag) => tag.isEmpty),
    hasChords: songTextOf(map).hasChords,
  );

  static List<String> _strings(Object? list) =>
      ((list??[]) as List).whereType<String>().toList();

}

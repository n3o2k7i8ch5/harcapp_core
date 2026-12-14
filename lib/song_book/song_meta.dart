import 'package:harcapp_core/values/people/contributor_ref.dart';

import 'contributor_data.dart';
import 'song_origin.dart';
import 'song_pool.dart';

export 'song_pool.dart';

/// Metadane piosenki — wszystko poza treścią (tekstem i chwytami). Tyle
/// wystarcza do spisu piosenek, sortowania, filtrów i wyszukiwania po
/// tytule czy autorach; treść trzyma [SongCore].
abstract class SongMeta{

  String get id;
  String get title;
  List<String> get hidTitles;
  List<SongOrigin> get origins;
  List<String> get authors;
  List<String> get composers;
  List<String> get performers;
  DateTime? get releaseDate;
  bool get showRelDateMonth;
  bool get showRelDateDay;

  List<ContributorRef> get contribRefs;
  ContributorData? get contributorData;
  String? get youtubeVideoId;

  /// Pełny link do filmu, ze schematem. `null`, gdy filmu nie ma. Jedno
  /// miejsce na ten napis — apka miała wersję bez `https://`, edytor z, i
  /// obie znaczyły to samo.
  String? get youtubeUrl {
    final id = youtubeVideoId;
    if (id == null || id.isEmpty) return null;
    return 'https://www.youtube.com/watch?v=$id';
  }
  /// Pula piosenki — jedno źródło dla [isOwn], [isOfficial] i [isHidden].
  /// Domyślnie z przedrostka id; repozytorium podaje ją wprost, bo wie,
  /// skąd piosenkę wzięło.
  SongPool get pool => SongPool.ofId(id);
  bool get isOwn => pool == SongPool.own;
  bool get isOfficial => pool == SongPool.official;
  bool get isHidden => pool == SongPool.hidden;

  List<String> get tags;
  bool get hasChords;

  String get authorsStr => authors.join(', ');
  String get performersStr => performers.join(', ');
  String get composersStr => composers.join(', ');

}

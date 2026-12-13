import 'package:harcapp_core/values/people/contributor_ref.dart';

import 'song_core.dart' show ContributorData;
import 'song_origin.dart';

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
  bool get isOwn;

  /// Oficjalna piosenka śpiewnika — po przedrostku id.
  bool get isOfficial => id.length >= 3 && id.substring(0, 3) == 'o!_';
  /// Piosenka niejawna — po przedrostku id.
  bool get isConfid => id.length >= 4 && id.substring(0, 4) == 'oc!_';

  List<String> get tags;
  bool get hasChords;

  late final String authorsStr = _authorsStr;
  String get _authorsStr{
    String value = '';
    for(int i=0; i<authors.length; i++) {
      String author = authors[i];
      value += author;
      if(i < authors.length - 1)
        value += ', ';
    }

    return value;
  }

  late final String performersStr = _performersStr;
  String get _performersStr{
    String value = '';
    for(int i=0; i<performers.length; i++) {
      String performer = performers[i];
      value += performer;
      if(i < performers.length - 1)
        value += ', ';
    }

    return value;
  }

  late final String composersStr = _composersStr;
  String get _composersStr{
    String value = '';
    for(int i=0; i<composers.length; i++) {
      String composer = composers[i];
      value += composer;
      if(i < composers.length - 1)
        value += ', ';
    }

    return value;
  }

}

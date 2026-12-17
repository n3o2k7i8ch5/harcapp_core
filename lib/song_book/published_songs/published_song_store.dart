import 'package:harcapp_core/values/people/contributor_ref.dart';

import '../song.dart';
import '../song_store.dart';

/// Śpiewnik: piosenki oficjalne i ukryte, tylko do odczytu. Implementacja
/// na bazie SQLite — `DriftPublishedSongStore`.
abstract interface class PublishedSongStore implements SongStore{

  /// Osoby dodające piosenki z puli ([SongPool.official] albo
  /// [SongPool.hidden]), w kolejności [headers]: id → osoby. Tylko piosenki,
  /// które je mają. Dla rankingu osób dodających.
  Future<Map<String, List<ContributorRef>>> contributorRefs(SongPool pool);

}

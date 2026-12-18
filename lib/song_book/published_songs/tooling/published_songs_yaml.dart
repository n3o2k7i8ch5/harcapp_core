import 'dart:io';

import '../../legacy_song_map.dart';
import '../../song_pool.dart';
import '../../song_yaml.dart';

export '../../song_yaml.dart';

/// Śpiewnik w gicie: jeden plik YAML na piosenkę ([songToYaml]), w dwóch
/// folderach — [officialDir] i [hiddenDir] (ukryte). Kolejność śpiewnika nie
/// jest nigdzie zapisana: liczy się z tytułu ([compareSongTitles]).
///
/// Z YAML-i powstaje [dbFile] — plik bazy, który apka i strona czytają —
/// i [versionFile], po którym apka poznaje, że ma podmienić swoją kopię bazy
/// (`PublishedSongsDbFile`). Oba generowane, nie do ręcznej edycji. Plik bazy
/// jest w git LFS.
///
/// Bez Fluttera: korzysta z tego też narzędzie (`tool/published_songs.dart`).
class PublishedSongsYaml{

  static const String officialDir = 'songs/official';
  static const String hiddenDir = 'songs/hidden';
  static const String dbFile = 'assets/songs/published_songs.db';
  static const String versionFile = 'assets/songs/published_songs.version';

  /// Ścieżka pliku piosenki (względem korzenia): folder puli z przedrostka id
  /// i [songYamlFileName].
  static String pathOf(String id) => switch(SongPool.ofId(id)){
    SongPool.official => '$officialDir/${songYamlFileName(id)}',
    SongPool.hidden => '$hiddenDir/${songYamlFileName(id)}',
    SongPool.own => throw ArgumentError.value(id, 'id', 'bez przedrostka „o!_” albo „oc!_”'),
  };

  /// Piosenki obu pul w kolejności śpiewnika.
  final List<YamlSong> official;
  final List<YamlSong> hidden;

  const PublishedSongsYaml(this.official, this.hidden);

  /// Czyta foldery [officialDir] i [hiddenDir] w [root]. Rzuca [SongFileError]
  /// przy pierwszym złym pliku: śpiewnik z dziurą nie powinien wyjść do apki.
  /// Pilnuje też tego, co inaczej wyszłoby dopiero przy wgrywaniu do bazy:
  /// id z przedrostkiem innej puli niż folder i to samo id w obu folderach.
  static PublishedSongsYaml read(String root){
    final Map<String, String> pathById = {};
    return PublishedSongsYaml(
      _readDir(Directory('$root/$officialDir'), SongPool.official, pathById),
      _readDir(Directory('$root/$hiddenDir'), SongPool.hidden, pathById),
    );
  }

  static List<YamlSong> _readDir(Directory dir, SongPool pool, Map<String, String> pathById){
    if(!dir.existsSync()) return [];
    final List<File> files = dir.listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith(kSongYamlExtension))
        .toList();
    final List<YamlSong> songs = [];
    for(final File file in files){
      final String name = file.uri.pathSegments.last;
      final YamlSong read;
      try {
        read = songFromYaml(file.readAsStringSync());
      } on Object catch(e){
        throw SongFileError(file.path, '$e');
      }
      final String id = read.$1;
      final Map<String, Object?> song = Map<String, Object?>.from(upgradeLegacySongMap(read.$2));
      if(songYamlFileName(id) != name)
        throw SongFileError(file.path, 'nazwa pliku powinna być ${songYamlFileName(id)} (z id „$id”)');
      if(SongPool.ofId(id) != pool)
        throw SongFileError(file.path, 'id „$id” nie pasuje do folderu: ${_prefixHint(pool)}');
      if(song['title'] is! String)
        throw SongFileError(file.path, 'brak tytułu');
      final String? other = pathById[id];
      if(other != null)
        throw SongFileError(file.path, 'to samo id co w $other');
      pathById[id] = file.path;
      songs.add((id, song));
    }
    songs.sort(compareSongTitles);
    return songs;
  }

  static String _prefixHint(SongPool pool) => switch(pool){
    SongPool.official => 'w $officialDir id zaczyna się od „o!_”',
    SongPool.hidden => 'w $hiddenDir id zaczyna się od „oc!_”',
    SongPool.own => throw ArgumentError.value(pool),
  };

}

class SongFileError implements Exception{
  final String path;
  final String message;
  const SongFileError(this.path, this.message);
  @override
  String toString() => '$path: $message';
}

import 'dart:io';

import 'package:path/path.dart' as p;

import '../../hrcpsng_file.dart';
import '../../song.dart';
import '../../song_map_keys.dart';
import 'published_songs_yaml.dart';

/// Piosenki z pliku `.hrcpsng` (zip albo stary JSON) albo z katalogu
/// z YAML-ami (`official/`, `hidden/`) do YAML-i śpiewnika
/// (`tool/published_songs.dart import`).
///
/// Bez Fluttera: korzysta z tego narzędzie.
abstract final class PublishedSongsImport{

  /// Piosenki z [path]. Każda przechodzi przez [Song], więc zapis jest
  /// kanoniczny. Cały plik odpada, zanim cokolwiek się zapisze, gdy ma
  /// zdublowane id ([HrcpsngDuplicateIdError]) albo piosenkę ze śladem
  /// piosenkomatu — to plik z przeglądu, `reviewed-*` zamiast `final-*`
  /// ([HrcpsngImportError]).
  static List<Song> read(String path){
    final HrcpsngSongs<Song> songs = FileSystemEntity.isDirectorySync(path)?
      HrcpsngFile.decodeFiles(_filesIn(Directory(path)), _songbookSongOf):
      HrcpsngFile.decode(File(path).readAsBytesSync(), _songbookSongOf);
    if(songs.duplicateIds.isNotEmpty) throw HrcpsngDuplicateIdError(songs.duplicateIds);
    return songs.all;
  }

  /// Zapisuje [songs] w śpiewniku w [root]: nowe i podmiany po id.
  static ({int added, int replaced}) write(String root, List<Song> songs){
    int added = 0, replaced = 0;
    for(final Song song in songs){
      final File file = File(p.join(root, PublishedSongsYaml.pathOf(song.id)));
      file.parent.createSync(recursive: true);
      file.existsSync()? replaced++: added++;
      file.writeAsStringSync(songToYaml(song.id, song.toMap()));
    }
    return (added: added, replaced: replaced);
  }

  /// Pliki katalogu: (ścieżka względem [dir], treść).
  static List<(String, List<int>)> _filesIn(Directory dir) => [
    for(final File file in dir.listSync(recursive: true).whereType<File>())
      (p.posix.joinAll(p.split(p.relative(file.path, from: dir.path))), file.readAsBytesSync()),
  ];

  static Song _songbookSongOf(String id, Map map){
    if(map.containsKey(SongKeys.PARAM_PIOSENKOMAT)) throw _PiosenkomatFieldError(id);
    return Song.fromMap(id, map);
  }

}

class _PiosenkomatFieldError implements HrcpsngExplainedError{
  final String id;
  const _PiosenkomatFieldError(this.id);

  @override
  String get message => 'PublishedSongsImport: piosenka „$id” ma pole „${SongKeys.PARAM_PIOSENKOMAT}” — '
      'to plik z przeglądu (reviewed-*); do śpiewnika importuj final-*.';
}

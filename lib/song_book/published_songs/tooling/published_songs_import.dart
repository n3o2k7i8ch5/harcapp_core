import 'dart:io';

import 'package:path/path.dart' as p;

import '../../hrcpsng_file.dart';
import '../../legacy_song_map.dart';
import '../../song.dart';
import '../../song_map_keys.dart';
import '../../song_text.dart';
import 'published_songs_db_file.dart';
import 'published_songs_yaml.dart';

/// Piosenki z pliku `.hrcpsng` (zip albo stary JSON) albo z katalogu
/// z YAML-ami (`official/`, `hidden/`) do YAML-i śpiewnika
/// (`tool/published_songs.dart import`).
///
/// Bez Fluttera: korzysta z tego narzędzie.
abstract final class PublishedSongsImport{

  /// Piosenki z [path]. Każda przechodzi przez [Song], więc zapis jest
  /// kanoniczny. Cały plik odpada, zanim cokolwiek się zapisze, gdy ma
  /// zdublowane id ([HrcpsngDuplicateIdError]) albo piosenkę, której
  /// generator śpiewnika by nie przyjął: ze śladem piosenkomatu (`reviewed-*`
  /// zamiast `final-*`), bez tytułu albo z polem, które w bazie by zginęło
  /// ([publishedSongError]) — [HrcpsngImportError].
  static List<Song> read(String path){
    final HrcpsngSongs<Song> songs = switch(FileSystemEntity.typeSync(path)){
      FileSystemEntityType.directory => HrcpsngFile.decodeFiles(_filesIn(Directory(path)), _songbookSongOf),
      FileSystemEntityType.notFound => throw HrcpsngImportError('PublishedSongsImport.read', 'nie ma $path'),
      _ => HrcpsngFile.decode(File(path).readAsBytesSync(), _songbookSongOf),
    };
    if(songs.duplicateIds.isNotEmpty) throw HrcpsngDuplicateIdError(songs.duplicateIds);
    return songs.all;
  }

  /// Piosenki ze wszystkich [paths] jako jeden import — każda ścieżka jak
  /// w [read], a to samo id w dwóch ścieżkach to
  /// [PublishedSongsImportConflict].
  static List<Song> readAll(List<String> paths){
    final Map<String, String> pathById = {};
    final List<Song> songs = [];
    for(final String path in paths)
      for(final Song song in read(path)){
        if(pathById[song.id] case final other?)
          throw PublishedSongsImportConflict('PublishedSongsImport.readAll: „${song.id}” jest i w $other, i w $path');
        pathById[song.id] = path;
        songs.add(song);
      }
    return songs;
  }

  /// Zapisuje [songs] w śpiewniku w [root]: nowe i podmiany po id. Najpierw
  /// sprawdza wszystkie, potem pisze: plik, który już jest, musi być tą samą
  /// piosenką (to samo id), a dwie piosenki nie mogą trafić do jednego
  /// pliku — nazwa pliku to [songYamlFileName], która różne id potrafi skleić
  /// (`a b` i `a_b`, a na macOS także `Abc` i `abc`). Podmiana nie zmienia
  /// też formatu z innego niż [SongFormat.column]: edytor i piosenkomat znają
  /// tylko ten, więc poprawka piosenki np. w [SongFormat.inline] przyszłaby
  /// przeniesiona do kolumny i zgubiłaby chwyty przy sylabach. Inaczej
  /// [PublishedSongsImportConflict] i nic nie zapisane.
  static ({int added, int replaced}) write(String root, List<Song> songs){
    final Map<String, String> idByPath = {};
    final List<(File, Song)> planned = [];
    int replaced = 0;
    for(final Song song in songs){
      final String path = PublishedSongsYaml.pathOf(song.id);
      if(idByPath[path.toLowerCase()] case final other?)
        throw PublishedSongsImportConflict('PublishedSongsImport.write: „${song.id}” i „$other” trafiłyby do jednego pliku $path');
      idByPath[path.toLowerCase()] = song.id;

      final File file = File(p.join(root, path));
      if(file.existsSync()){
        final (String existingId, SongFormat existingFormat) = _songIn(file);
        if(existingId != song.id)
          throw PublishedSongsImportConflict('PublishedSongsImport.write: w $path jest „$existingId”, nie „${song.id}” — '
              'podmiana nadpisałaby inną piosenkę');
        final SongFormat format = song.content.body.format;
        if(existingFormat != SongFormat.column && format != existingFormat)
          throw PublishedSongsImportConflict('PublishedSongsImport.write: „${song.id}” jest w formacie ${existingFormat.formatName}, '
              'a import w ${format.formatName} — podmiana zgubiłaby zapis; popraw plik $path ręcznie');
        replaced++;
      }
      planned.add((file, song));
    }

    for(final (file, song) in planned){
      file.parent.createSync(recursive: true);
      file.writeAsStringSync(songToYaml(song.id, song.toMap()));
    }
    return (added: planned.length - replaced, replaced: replaced);
  }

  /// Id i format piosenki z pliku [file].
  static (String, SongFormat) _songIn(File file){
    try {
      final (String id, Map<String, Object?> map) = songFromYaml(file.readAsStringSync());
      return (id, SongFormat.fromMap(map[SongKeys.PARAM_FORMAT]));
    } on Object catch(e){
      throw SongFileError(file.path, '$e');
    }
  }

  /// Pliki katalogu: (ścieżka względem [dir], treść).
  static List<(String, List<int>)> _filesIn(Directory dir) => [
    for(final File file in dir.listSync(recursive: true).whereType<File>())
      (p.posix.joinAll(p.split(p.relative(file.path, from: dir.path))), file.readAsBytesSync()),
  ];

  static Song _songbookSongOf(String id, Map map){
    if(map.containsKey(SongKeys.PARAM_PIOSENKOMAT)) throw _SongbookSongError(id,
        'ma pole „${SongKeys.PARAM_PIOSENKOMAT}” — to plik z przeglądu (reviewed-*); do śpiewnika importuj final-*.');
    if(map[SongKeys.PARAM_TITLE] is! String) throw _SongbookSongError(id, 'brak tytułu');
    final Song song = Song.fromMap(id, map);
    if(publishedSongError(upgradeLegacySongMap(map), song) case final error?)
      throw _SongbookSongError(id, '$error — generator śpiewnika by jej nie przyjął');
    return song;
  }

}

class _SongbookSongError implements HrcpsngExplainedError{
  final String id;
  final String problem;
  const _SongbookSongError(this.id, this.problem);

  @override
  String get message => 'piosenka „$id” — $problem';
}

/// Import nie pasuje do śpiewnika albo sam do siebie: dwie piosenki do
/// jednego pliku, pod tą nazwą już inna piosenka, to samo id w dwóch
/// importowanych plikach. Same pliki mogą być dobre — to nie
/// [HrcpsngImportError].
class PublishedSongsImportConflict implements Exception{
  final String message;
  const PublishedSongsImportConflict(this.message);

  @override
  String toString() => 'PublishedSongsImportConflict: $message';
}

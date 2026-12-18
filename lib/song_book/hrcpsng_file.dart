// Plik piosenek `.hrcpsng`: zip z plikami YAML piosenek. Czytają go i piszą
// apka, strona, piosenkomat i narzędzie śpiewnika — bez Fluttera i bez
// `dart:io`.

import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import 'legacy_hrcpsng_json.dart';
import 'song.dart';
import 'song_editor/song_draft.dart';
import 'song_yaml.dart';

/// Rozszerzenie pliku piosenek.
const String kSongFileExtension = 'hrcpsng';

/// Czy [fileName] to plik piosenek (`.hrcpsng`). W środku to zip, ale jak
/// przy `.docx` liczy się tylko własne rozszerzenie.
bool isSongFileName(String fileName) =>
    fileName.toLowerCase().endsWith('.$kSongFileExtension');

/// Pliku piosenek nie da się odczytać. [message] to opis dla człowieka (co
/// i gdzie w pliku jest nie tak) — ten idzie do UI; [where] (klasa i funkcja)
/// dochodzi w [toString], do logów.
class HrcpsngImportError implements Exception {
  final String where;
  final String message;
  HrcpsngImportError(this.where, this.message);

  @override
  String toString() => 'HrcpsngImportError: $where: $message';
}

/// To samo id więcej niż raz — pliku z takimi piosenkami nie zapisujemy.
class HrcpsngDuplicateIdError implements Exception {
  final List<String> ids;
  HrcpsngDuplicateIdError(this.ids);

  String get message => 'Zdublowane id piosenek: ${ids.join(', ')}';

  @override
  String toString() => 'HrcpsngDuplicateIdError: $message';
}

/// Id bez przedrostka puli (`o!_`, `oc!_`) — w pliku piosenka leży w folderze
/// puli, więc bez przedrostka nie ma gdzie jej położyć.
class HrcpsngUnprefixedIdError implements Exception {
  final List<String> ids;
  HrcpsngUnprefixedIdError(this.ids);

  String get message => 'Id bez przedrostka „${SongPool.official.idPrefix}” albo „${SongPool.hidden.idPrefix}”: ${ids.join(', ')}';

  @override
  String toString() => 'HrcpsngUnprefixedIdError: $message';
}

/// Błąd odczytu piosenki, który wie o pliku coś, czego [HrcpsngFile] nie wie,
/// i ma dojść do człowieka własnymi słowami — zamiast ogólnego „błąd
/// dekodowania piosenki”, po którym nie widać, co naprawić.
abstract interface class HrcpsngExplainedError implements Exception {
  String get message;
}

/// Piosenka z mapy (bez id) — np. [Song.fromMap], [SongDraft.fromMap].
typedef HrcpsngSongReader<T> = T Function(String id, Map map);

/// Piosenki z pliku: oficjalne i ukryte, każde po tytule
/// ([compareSongTitles]). Zdublowane id wczytują się jako osobne piosenki;
/// [duplicateIds] mówi, które to — kto zapisuje dalej, musi je odrzucić.
class HrcpsngSongs<T>{
  final List<T> official;
  final List<T> hidden;
  final List<String> duplicateIds;

  const HrcpsngSongs(this.official, this.hidden, this.duplicateIds);

  List<T> get all => [...official, ...hidden];
}

/// Plik piosenek: zip z plikami `official/<id>.yaml` i `hidden/<id>.yaml`,
/// każdy w YAML-u śpiewnika ([songToYaml]); szkice z przeglądu mają w nim
/// dodatkowo ślad piosenkomatu. Folder to pula, a pula wynika z przedrostka
/// id. Kolejności w pliku nie ma — liczy się z tytułu, jak w śpiewniku.
///
/// Odczyt przyjmuje też stary JSON ([legacyHrcpsngSongMaps]).
abstract final class HrcpsngFile{

  static const String officialDir = 'official';
  static const String hiddenDir = 'hidden';

  /// Stała data wpisów — bez niej każdy zapis różniłby się bajtami.
  static final DateTime _entryTime = DateTime.utc(1980, 1, 1);

  /// Zip z piosenkami ([id], mapa piosenki jak `Song.toMap`). Ten sam zestaw
  /// daje ten sam zip niezależnie od kolejności: te same wpisy, daty
  /// i treść. Bajty skompresowanej treści zależą jednak od zlib platformy
  /// (VM, przeglądarka), więc pliki porównuje się po treści. Nazwa pliku to
  /// [songYamlFileName], a gdy dwa id dają tę samą (także bez względu na
  /// wielkość liter) — z sufiksem `_2`, `_3`…
  ///
  /// Rzuca [HrcpsngDuplicateIdError] i [HrcpsngUnprefixedIdError].
  static Uint8List encode(Iterable<(String id, Map song)> songs){
    final List<(String, Map)> sorted = songs.toList()..sort((a, b) => a.$1.compareTo(b.$1));

    final List<String> duplicates = _duplicatesOf([for(final (id, _) in sorted) id]);
    if(duplicates.isNotEmpty) throw HrcpsngDuplicateIdError(duplicates);
    final List<String> unprefixed = [for(final (id, _) in sorted) if(SongPool.ofId(id).isOwn) id];
    if(unprefixed.isNotEmpty) throw HrcpsngUnprefixedIdError(unprefixed);

    final Set<String> taken = {};
    final List<ArchiveFile> files = [
      for(final (id, song) in sorted)
        ArchiveFile.bytes(_uniquePath(id, taken), utf8.encode(songToYaml(id, song)))
          ..lastModTime = _entryTime.millisecondsSinceEpoch ~/ 1000
          ..compression = CompressionType.deflate,
    ]..sort((a, b) => a.name.compareTo(b.name));

    final Archive archive = Archive();
    for(final ArchiveFile file in files) archive.add(file);
    return ZipEncoder().encodeBytes(archive, modified: _entryTime);
  }

  /// Ścieżka w zipie: folder puli i [songYamlFileName], wolna w [taken].
  static String _uniquePath(String id, Set<String> taken){
    final String dir = SongPool.ofId(id).isHidden? hiddenDir: officialDir;
    final String fileName = songYamlFileName(id);
    final String stem = fileName.substring(0, fileName.length - kSongYamlExtension.length);
    String path = '$dir/$fileName';
    for(int n = 2; !taken.add(path.toLowerCase()); n++)
      path = '$dir/${stem}_$n$kSongYamlExtension';
    return path;
  }

  static HrcpsngSongs<Song> decodeSongs(List<int> bytes) => decode(bytes, Song.fromMap);

  /// Szkice ze śladem piosenkomatu, gdy plik go ma (warsztat, piosenkomat).
  static HrcpsngSongs<SongDraft> decodeDrafts(List<int> bytes) => decode(bytes, SongDraft.fromMap);

  /// Piosenki z pliku: zip albo stary JSON (pierwszy znak `{`,
  /// [legacyHrcpsngSongMaps]). Rzuca [HrcpsngImportError].
  static HrcpsngSongs<T> decode<T>(List<int> bytes, HrcpsngSongReader<T> read) =>
      isLegacyHrcpsngJson(bytes)?
        _fromMaps(legacyHrcpsngSongMaps(bytes), read):
        decodeFiles(_zipEntries(bytes), read);

  static const String _notSongFile = 'to nie zip z piosenkami ani stary plik JSON';

  /// Pliki zipa: (ścieżka, treść). Rzuca [HrcpsngImportError], gdy to nie
  /// zip, zip jest ucięty albo wpis jest uszkodzony — dekoder sam o uciętym
  /// zipie nie powie, tylko odda puste archiwum.
  static List<(String, List<int>)> _zipEntries(List<int> bytes){
    if(!_isZip(bytes)) throw HrcpsngImportError('HrcpsngFile.decode', _notSongFile);
    final ZipDecoder decoder = ZipDecoder();
    final Archive archive;
    try {
      archive = decoder.decodeBytes(bytes);
    } catch(e){
      throw HrcpsngImportError('HrcpsngFile.decode', '$_notSongFile ($e)');
    }
    final ZipDirectory directory = decoder.directory;
    if(directory.filePosition < 0)
      throw HrcpsngImportError('HrcpsngFile.decode', 'zip jest ucięty albo uszkodzony (nie ma spisu plików)');
    if(directory.fileHeaders.length != directory.totalCentralDirectoryEntries)
      throw HrcpsngImportError('HrcpsngFile.decode', 'uszkodzony spis plików zipa');
    return [
      for(final ArchiveFile file in archive.files)
        if(file.isFile) (file.name, _contentOf(file)),
    ];
  }

  /// Treść wpisu zipa, rozpakowana i sprawdzona sumą CRC.
  static List<int> _contentOf(ArchiveFile file){
    try {
      final Uint8List content = file.content;
      if(file.crc32 case final int crc when getCrc32(content) != crc)
        throw const FormatException('zła suma kontrolna');
      return content;
    } catch(e){
      throw HrcpsngImportError('HrcpsngFile.decode', 'uszkodzony plik ${file.name} w zipie ($e)');
    }
  }

  /// Sygnatura zipa: wpis (`PK\x03\x04`), pusty zip (`PK\x05\x06`) albo
  /// zip dzielony (`PK\x07\x08`).
  static bool _isZip(List<int> bytes) =>
      bytes.length >= 4 && bytes[0] == 0x50 && bytes[1] == 0x4B &&
      ((bytes[2] == 3 && bytes[3] == 4) || (bytes[2] == 5 && bytes[3] == 6) || (bytes[2] == 7 && bytes[3] == 8));

  /// Piosenki z plików YAML (ścieżka względem korzenia zipa albo katalogu,
  /// treść): `official/*.yaml` i `hidden/*.yaml`, także pod jednym
  /// folderem-opakowaniem. Pliki ukryte (`.DS_Store`, `.gitkeep`, `._*`…),
  /// `__MACOSX/` i pliki spoza folderów pul są pomijane; plik w folderze
  /// puli, który nie jest piosenką na swoim miejscu, to błąd — lepiej stanąć,
  /// niż po cichu zgubić piosenkę. Tak samo, gdy są pliki, a żadnej piosenki.
  /// Id z pola `id`, nie z nazwy pliku; jego przedrostek musi pasować do
  /// folderu. Rzuca [HrcpsngImportError].
  static HrcpsngSongs<T> decodeFiles<T>(Iterable<(String path, List<int> bytes)> files, HrcpsngSongReader<T> read){
    final List<HrcpsngMapSong> raw = [];
    bool hasOtherFiles = false;
    for(final (path, bytes) in files){
      final List<String> segments = path.replaceAll('\\', '/').split('/')..removeWhere((s) => s.isEmpty || s == '.');
      if(segments.any(_isHidden)) continue;
      final SongPool? pool = _poolOfPath(segments, path);
      if(pool == null){
        hasOtherFiles = true;
        continue;
      }
      final YamlSong song;
      try {
        song = songFromYaml(utf8.decode(bytes));
      } catch(e){
        throw HrcpsngImportError('HrcpsngFile.decodeFiles', 'piosenka $path nie do odczytania ($e)');
      }
      final (id, map) = song;
      if(SongPool.ofId(id) != pool)
        throw HrcpsngImportError('HrcpsngFile.decodeFiles', '$path — id „$id” nie pasuje do folderu '
            '(w $officialDir/ id zaczyna się od „${SongPool.official.idPrefix}”, w $hiddenDir/ od „${SongPool.hidden.idPrefix}”)');
      raw.add((id: id, song: map, source: path));
    }
    if(raw.isEmpty && hasOtherFiles)
      throw HrcpsngImportError('HrcpsngFile.decodeFiles', 'nie ma tu folderów $officialDir/ ani $hiddenDir/ z piosenkami');
    return _fromMaps(raw, read);
  }

  /// Plik albo folder ukryty: z kropką na początku (`.DS_Store`, `.gitkeep`,
  /// kopie edytorów) albo `__MACOSX/` z zipa z Findera. Piosenki tak się nie
  /// nazywają.
  static bool _isHidden(String segment) => segment.startsWith('.') || segment == '__MACOSX';

  /// Pula pliku z jego ścieżki ([segments]) albo `null`, gdy plik leży poza
  /// folderami pul. W folderze puli wolno leżeć tylko plikom `.yaml`, bez
  /// podfolderów, a sam folder — w korzeniu albo pod jednym folderem-
  /// opakowaniem. Rzuca [HrcpsngImportError].
  static SongPool? _poolOfPath(List<String> segments, String path){
    final int at = segments.indexWhere((s) => _poolOfDir(s.toLowerCase()) != null);
    if(at < 0) return null;
    final SongPool pool = _poolOfDir(segments[at].toLowerCase())!;
    final String dir = pool.isHidden? hiddenDir: officialDir;
    final String? problem =
      segments[at] != dir? 'folder ma się nazywać „$dir”':
      at > 1? 'folder $dir/ może leżeć najwyżej w jednym folderze':
      segments.length != at + 2? 'w folderze $dir/ nie może być podfolderów':
      !segments.last.endsWith(kSongYamlExtension)? 'w folderze $dir/ leżą tylko pliki $kSongYamlExtension':
      null;
    if(problem != null) throw HrcpsngImportError('HrcpsngFile.decodeFiles', '$path — $problem');
    return pool;
  }

  static SongPool? _poolOfDir(String name) => switch(name){
    officialDir => SongPool.official,
    hiddenDir => SongPool.hidden,
    _ => null,
  };

  /// Piosenki z map już wyjętych z pliku: [read] na każdej, kolejność
  /// z tytułu, pula z przedrostka id, duplikaty policzone. Wspólny koniec
  /// odczytu zipa, katalogu i starego JSON-a. Rzuca [HrcpsngImportError].
  static HrcpsngSongs<T> _fromMaps<T>(List<HrcpsngMapSong> raw, HrcpsngSongReader<T> read){
    final List<(int, HrcpsngMapSong)> sorted = raw.indexed.toList()..sort((a, b){
      final int byTitle = compareSongTitles(_yamlSongOf(a.$2), _yamlSongOf(b.$2));
      if(byTitle != 0) return byTitle;
      final int bySource = a.$2.source.compareTo(b.$2.source);
      return bySource != 0? bySource: a.$1.compareTo(b.$1);
    });

    final List<T> official = [], hidden = [];
    for(final (_, (:id, :song, :source)) in sorted){
      final T value;
      try {
        value = read(id, song as Map);
      } on HrcpsngExplainedError catch(e){
        throw HrcpsngImportError('HrcpsngFile.decode', e.message);
      } catch(e){
        final String? key = song is Map? _failingKeyOf(id, song, read): null;
        throw HrcpsngImportError('HrcpsngFile.decode', 'błąd dekodowania piosenki $source'
            '${key == null? '': ' w polu „$key”'} ($e)');
      }
      (SongPool.ofId(id).isHidden? hidden: official).add(value);
    }
    return HrcpsngSongs(official, hidden, _duplicatesOf([for(final (_, s) in sorted) s.id]));
  }

  /// Pole, bez którego [read] przechodzi — do komunikatu, bo błąd typu sam
  /// pola nie nazywa. `null`, gdy żadne samo nie wystarcza.
  static String? _failingKeyOf<T>(String id, Map song, HrcpsngSongReader<T> read){
    for(final Object? key in song.keys){
      try {
        read(id, Map.of(song)..remove(key));
        return '$key';
      } catch(_){}
    }
    return null;
  }

  static YamlSong _yamlSongOf(HrcpsngMapSong song) => (song.id, switch(song.song){
    final Map<String, Object?> map => map,
    _ => const {},
  });

  static List<String> _duplicatesOf(Iterable<String> ids){
    final Set<String> seen = {};
    return {for(final String id in ids) if(!seen.add(id)) id}.toList();
  }

}

/// Piosenka z pliku przed odczytem: id, mapa (albo co tam leży) i skąd jest
/// (ścieżka w zipie, id w starym JSON-ie) — do komunikatów o błędach.
typedef HrcpsngMapSong = ({String id, Object? song, String source});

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

/// Czy [fileName] to plik piosenek: `.hrcpsng` albo `.hrcpsng.zip` (tak go
/// czasem nazywa przeglądarka albo system, który rozpoznał zip).
bool isSongFileName(String fileName){
  final String name = fileName.toLowerCase();
  return name.endsWith('.$kSongFileExtension') || name.endsWith('.$kSongFileExtension.zip');
}

class HrcpsngImportError implements Exception {
  final String message;
  HrcpsngImportError(this.message);

  @override
  String toString() => 'HrcpsngImportError: $message';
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
/// Odczyt przyjmuje też stary JSON ([decodeLegacyHrcpsng]).
abstract final class HrcpsngFile{

  static const String officialDir = 'official';
  static const String hiddenDir = 'hidden';

  /// Stała data wpisów: ten sam zestaw piosenek to te same bajty.
  static final DateTime _entryTime = DateTime.utc(1980, 1, 1);

  /// Zip z piosenkami ([id], mapa piosenki jak `Song.toMap`). Ten sam zestaw
  /// daje te same bajty, niezależnie od kolejności. Nazwa pliku to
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
  /// [decodeLegacyHrcpsng]). Rzuca [HrcpsngImportError].
  static HrcpsngSongs<T> decode<T>(List<int> bytes, HrcpsngSongReader<T> read){
    if(isLegacyHrcpsngJson(bytes)) return decodeLegacyHrcpsng(bytes, read);

    // Dekoder zipa bez sygnatury po cichu oddaje puste archiwum.
    final Archive archive;
    try {
      if(!_isZip(bytes)) throw const FormatException();
      archive = ZipDecoder().decodeBytes(bytes);
    } catch(_){
      throw HrcpsngImportError('Błąd odczytu pliku (to nie zip z piosenkami ani stary plik JSON)');
    }
    return decodeFiles([
      for(final ArchiveFile file in archive.files)
        if(file.isFile) (file.name, file.content),
    ], read);
  }

  /// Sygnatura zipa: wpis (`PK\x03\x04`), pusty zip (`PK\x05\x06`) albo
  /// zip dzielony (`PK\x07\x08`).
  static bool _isZip(List<int> bytes) =>
      bytes.length >= 4 && bytes[0] == 0x50 && bytes[1] == 0x4B &&
      ((bytes[2] == 3 && bytes[3] == 4) || (bytes[2] == 5 && bytes[3] == 6) || (bytes[2] == 7 && bytes[3] == 8));

  /// Piosenki z plików YAML (ścieżka względem korzenia zipa albo katalogu,
  /// treść). Liczą się tylko `official/*.yaml` i `hidden/*.yaml`, także pod
  /// jednym folderem-opakowaniem; reszta (`__MACOSX/`, `._*`, `.DS_Store`)
  /// jest pomijana. Id z pola `id`, nie z nazwy pliku; jego przedrostek musi
  /// pasować do folderu. Rzuca [HrcpsngImportError].
  static HrcpsngSongs<T> decodeFiles<T>(Iterable<(String path, List<int> bytes)> files, HrcpsngSongReader<T> read){
    final List<HrcpsngMapSong> raw = [];
    for(final (path, bytes) in files){
      final SongPool? pool = _poolOfPath(path);
      if(pool == null) continue;
      final YamlSong song;
      try {
        song = songFromYaml(utf8.decode(bytes));
      } catch(e){
        throw HrcpsngImportError('Błąd odczytu pliku (zły YAML w $path: $e)');
      }
      final (id, map) = song;
      if(SongPool.ofId(id) != pool)
        throw HrcpsngImportError('Błąd odczytu pliku ($path: id „$id” nie pasuje do folderu — '
            'w $officialDir/ id zaczyna się od „${SongPool.official.idPrefix}”, w $hiddenDir/ od „${SongPool.hidden.idPrefix}”)');
      raw.add((id: id, song: map, source: path));
    }
    return fromMaps(raw, read);
  }

  /// Pula z folderu ścieżki albo `null`, gdy to nie plik piosenki.
  static SongPool? _poolOfPath(String path){
    final List<String> segments = path.replaceAll('\\', '/').split('/')..removeWhere((s) => s.isEmpty);
    if(segments.any((s) => s.startsWith('.') || s == '__MACOSX')) return null;
    if(segments.length < 2 || segments.length > 3) return null;
    if(!segments.last.toLowerCase().endsWith(kSongYamlExtension)) return null;
    return switch(segments[segments.length - 2]){
      officialDir => SongPool.official,
      hiddenDir => SongPool.hidden,
      _ => null,
    };
  }

  /// Piosenki z map już wyjętych z pliku: [read] na każdej, kolejność
  /// z tytułu, pula z przedrostka id, duplikaty policzone. Wspólny koniec
  /// odczytu zipa, katalogu i starego JSON-a. Rzuca [HrcpsngImportError].
  static HrcpsngSongs<T> fromMaps<T>(List<HrcpsngMapSong> raw, HrcpsngSongReader<T> read){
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
        throw HrcpsngImportError(e.message);
      } catch(_){
        throw HrcpsngImportError('Błąd odczytu pliku (błąd dekodowania piosenki $source)');
      }
      (SongPool.ofId(id).isHidden? hidden: official).add(value);
    }
    return HrcpsngSongs(official, hidden, _duplicatesOf([for(final (_, s) in sorted) s.id]));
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

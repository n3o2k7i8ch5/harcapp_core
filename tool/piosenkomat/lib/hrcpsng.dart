import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:harcapp_core/song_book/hrcpsng_file.dart';
import 'package:harcapp_core/song_book/legacy_hrcpsng_json.dart';
import 'package:harcapp_core/song_book/song.dart';
import 'package:harcapp_core/song_book/song_editor/song_draft.dart';
import 'package:harcapp_core/song_book/published_songs/tooling/published_songs_db_file.dart';
import 'package:harcapp_core/song_book/published_songs/tooling/published_songs_yaml.dart';
import 'package:path/path.dart' as p;

import 'similarity.dart';

/// Piosenki już w apce, do porównań — z pliku bazy śpiewnika, tak jak czyta
/// je apka: refren z osobnego pola wchodzi do tekstu tak samo, jak
/// w zgłoszeniu.
Future<SongbookIndex> loadBook(String path) async {
  if (!File(path).existsSync()) {
    throw FileSystemException('Nie znaleziono śpiewnika', path);
  }
  final List<Song> songs;
  try {
    songs = await PublishedSongsDbFile.read(path);
  } on Object catch (e) {
    throw FileSystemException(
        'To nie plik bazy śpiewnika (pobrany z LFS? `git lfs pull`): $e', path);
  }
  return SongbookIndex([
    for (final song in songs)
      (song: song, profile: SongSimilarityProfile.of(song)),
  ]);
}

/// Nadaje zdublowanym id sufiks `~2`, `~3`… **w piosenkach**, zanim cokolwiek
/// trafi do planu i do pliku: pliku ze zdublowanym id `encodeHrcpsng` nie
/// zapisze, a dwie piosenki o tym samym tytule i wykonawcy muszą się dać
/// rozróżnić po przeglądzie.
void assignUniqueIds(List<SongDraft> songs) {
  final taken = <String>{};
  for (final song in songs) {
    song.id = uniqueName(song.id, taken.contains);
    taken.add(song.id);
  }
}

/// [base], a gdy zajęte — `base~2`, `base~3`… Id piosenek łączy `~`, stałe
/// w `people.dart` — `_`.
String uniqueName(String base, bool Function(String) taken, {String separator = '~'}) {
  var unique = base;
  for (var n = 2; taken(unique); n++) {
    unique = '$base$separator$n';
  }
  return unique;
}

/// Plik `.hrcpsng` (zip YAML-i, [HrcpsngFile.encode]). [withPiosenkomatData]
/// wypuszcza do pliku uwagi piosenkomatu. Włączamy je dla plików przebiegu,
/// bo to one niosą przegląd; do bazy piosenek to pole nie ma prawa dojechać.
/// Zdublowane id to [HrcpsngDuplicateIdError], nie cicha zmiana id przy
/// zapisie.
///
/// Folder w zipie wyznacza przedrostek id, jak na stronie: poprawka piosenki
/// `oc!_…` w `final-*` leży w `hidden/`.
Uint8List encodeHrcpsng(List<SongDraft> songs, {bool withPiosenkomatData = false}) =>
    HrcpsngFile.encode([
      for (final song in songs) (song.id, song.toMap(withPiosenkomatData: withPiosenkomatData)),
    ]);

void writeHrcpsng(String path, List<SongDraft> songs,
        {bool withPiosenkomatData = false}) =>
    writeBytes(path,
        encodeHrcpsng(songs, withPiosenkomatData: withPiosenkomatData));

/// [text] w UTF-8 przez [writeBytes].
void writeText(String path, String text) => writeBytes(path, utf8.encode(text));

/// Zapis z założeniem katalogów po drodze — każdy plik przebiegu tak ląduje.
/// Najpierw do pliku obok, potem zmiana nazwy (atomowa na jednym dysku):
/// przerwany zapis nie zostawia uciętego pliku w miejscu dobrego.
void writeBytes(String path, List<int> bytes) {
  File(path).parent.createSync(recursive: true);
  File('$path.tmp')
    ..writeAsBytesSync(bytes, flush: true)
    ..renameSync(path);
}

/// Piosenki z pliku `.hrcpsng` (zip albo stary JSON), tym samym parserem, co
/// strona.
List<SongDraft> readHrcpsng(String path) {
  final file = File(path);
  if (!file.existsSync()) throw FileSystemException('Nie ma pliku piosenek', path);
  try {
    return HrcpsngFile.decodeDrafts(file.readAsBytesSync()).all;
  } on HrcpsngImportError catch (e) {
    throw FileSystemException(e.message, path);
  }
}

/// TYMCZASOWE — usunąć razem z `legacy_hrcpsng_json.dart` (lista tam).
///
/// Własny plik przebiegu (`candidates-*`, `final-*`) zapisany jeszcze starym
/// JSON-em przepisuje w miejscu na zip ([writeBytes]) — dalej przebieg zna
/// już tylko zip. Tylko dla plików, które piosenkomat sam pisze: eksportu ze
/// strony (`reviewed-*`) ani plików od ludzi nie rusza. Plik, którego nie da
/// się zapisać zipem (np. zdublowane id po ręcznej edycji), zostaje, jaki
/// był. Zwraca, czy przepisał.
bool upgradeLegacyHrcpsng(String path) {
  final file = File(path);
  if (!file.existsSync()) return false;
  final bytes = file.readAsBytesSync();
  if (!isLegacyHrcpsngJson(bytes)) return false;
  final Uint8List zip;
  try {
    zip = encodeHrcpsng(HrcpsngFile.decodeDrafts(bytes).all, withPiosenkomatData: true);
  } on Exception catch (e) {
    stderr.writeln('upgradeLegacyHrcpsng: $path zostaje starym JSON-em — $e');
    return false;
  }
  writeBytes(path, zip);
  stdout.writeln('upgradeLegacyHrcpsng: $path — stary JSON przepisany na zip.');
  return true;
}

/// Czy w pliku `.hrcpsng` pod [path] leżą te same piosenki, co w [bytes] —
/// po treści, nie po bajtach: bajty zipa zależą od zlib platformy. Plik,
/// którego nie ma albo nie da się odczytać, się nie zgadza.
bool hrcpsngHasSameSongs(String path, Uint8List bytes) {
  final file = File(path);
  if (!file.existsSync()) return false;
  try {
    return _songsFingerprint(file.readAsBytesSync()) == _songsFingerprint(bytes);
  } on HrcpsngImportError {
    return false;
  }
}

/// Odcisk piosenek pliku do porównań: piosenki po id, każda jako JSON ze
/// śladem.
String _songsFingerprint(List<int> bytes) {
  final songs = [
    for (final s in HrcpsngFile.decodeDrafts(bytes).all) (s.id, jsonEncode(s.toMap(withPiosenkomatData: true))),
  ]..sort((a, b) => a.$1 != b.$1 ? a.$1.compareTo(b.$1) : a.$2.compareTo(b.$2));
  return jsonEncode([for (final (id, json) in songs) [id, json]]);
}

/// Plik bazy śpiewnika (`PublishedSongsYaml.dbFile`) szukany w górę. Inna
/// ścieżka — `--songs-db`.
String defaultSongsDbPath() {
  var dir = Directory.current;
  for (var i = 0; i < 8; i++) {
    final here = File(p.join(dir.path, PublishedSongsYaml.dbFile));
    if (here.existsSync()) return here.path;
    dir = dir.parent;
  }
  return PublishedSongsYaml.dbFile;
}

/// Poprawka do podmiany w `published_songs`: id w apce, tytuł po poprawce i czy cel
/// był zgadnięty — przy zgadniętym trzeba zerknąć, zanim podmienisz.
typedef Replacement = ({String id, String title, bool guessed});

/// Piosenki do wgrania w `published_songs`: kopie [songs] bez śladu piosenkomatu.
/// Same [songs] zostają nietknięte, więc przegląd da się czytać i przed,
/// i po. Przy poprawkach kopia dostaje **`id = correction_target`**: w apce
/// piosenki są referencjonowane po id (ulubione, albumy, oceny), więc
/// poprawiony tytuł nie może zmienić id. Obok lista „co podmienić”.
({List<SongDraft> songs, List<Replacement> replacements}) stripPiosenkomat(List<SongDraft> songs) {
  final stripped = <SongDraft>[];
  final replacements = <Replacement>[];
  for (final s in songs) {
    final copy = s.copy(withContributorData: true);
    final data = s.piosenkomatData;
    if (data != null && data.isCorrection && data.correctionTarget != null) {
      copy.id = data.correctionTarget!;
      replacements.add((id: copy.id, title: copy.title, guessed: data.correctionTargetGuessed));
    }
    // Pamięć o pierwowzorze jest robocza: w bazie piosenka nie ma po co
    // pamiętać, że powstała z poprawiania — tam liczy się jej dzisiejsza treść.
    copy.basedOnSongId = null;
    stripped.add(copy);
  }
  return (songs: stripped, replacements: replacements);
}

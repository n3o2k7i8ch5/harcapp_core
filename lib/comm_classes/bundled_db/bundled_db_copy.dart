import 'dart:io';

import 'bundled_db_asset.dart';

/// Kopia bazy z [asset] w pliku [path] na urządzeniu. Kopiowana, gdy pliku
/// nie ma albo wersja w assetach jest inna niż przy ostatnim kopiowaniu
/// (zapisana obok, w `[path].version`) — po aktualizacji apki w bazie nie
/// zostają stare dane, a bez pliku SQLite nie utworzy pustej bazy.
///
/// Tylko `dart:io` — na webie bazę otwiera się w pamięci z [BundledDbAsset.load].
Future<void> copyBundledDbIfStale(BundledDbAsset asset, String path) async {
  final File file = File(path);
  final File versionFile = File('$path.version');
  final String? version = await asset.version();
  final String? copied = versionFile.existsSync()? versionFile.readAsStringSync().trim(): null;
  if(file.existsSync() && (version == null || version == copied)) return;

  file.parent.createSync(recursive: true);
  // Najpierw obok, potem podmiana — przerwane kopiowanie nie zostawi połowy
  // bazy. Osobny plik na każde kopiowanie: apka i wątek synchronizacji mogą
  // kopiować naraz.
  final File tmp = File('$path.${DateTime.now().microsecondsSinceEpoch}.tmp');
  try {
    await tmp.writeAsBytes(await asset.load(), flush: true);
    await tmp.rename(path);
  } on Object {
    if(tmp.existsSync()) await tmp.delete();
    rethrow;
  }
  if(version != null) await versionFile.writeAsString(version, flush: true);
  else if(versionFile.existsSync()) await versionFile.delete();
}

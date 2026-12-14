import 'dart:io';

import 'package:drift/native.dart';

import '../source/published_songs_asset.dart';
import 'published_songs_db.dart';

/// Baza śpiewnika w apce: kopia pliku z assetów pod [path]. Kopiowana od
/// nowa, gdy wersja w assetach jest inna niż przy ostatnim kopiowaniu
/// (zapisana obok, w `[path].version`) — po aktualizacji apki w bazie nie
/// zostaje stary śpiewnik.
Future<PublishedSongsDb> openPublishedSongsDb(PublishedSongsAsset asset, {String? path}) async {
  if(path == null) throw ArgumentError.notNull('path');
  final File file = File(path);
  final File versionFile = File('$path.version');
  final String? version = await asset.version();
  final String? copied = versionFile.existsSync()? versionFile.readAsStringSync(): null;
  if(version != null && (version != copied || !file.existsSync())){
    file.parent.createSync(recursive: true);
    // Najpierw obok, potem podmiana — przerwane kopiowanie nie zostawi
    // połowy bazy.
    final File tmp = File('$path.tmp');
    await tmp.writeAsBytes(await asset.load(), flush: true);
    await tmp.rename(path);
    await versionFile.writeAsString(version, flush: true);
  }
  return PublishedSongsDb(NativeDatabase.createInBackground(file));
}

import 'dart:io';

import 'package:drift/native.dart';

import '../../../comm_classes/bundled_db/bundled_db_copy.dart';
import '../published_songs_asset.dart';
import 'published_songs_db.dart';

/// Baza śpiewnika w apce: kopia pliku z assetów pod [path]
/// ([copyBundledDbIfStale]) — po aktualizacji apki w bazie nie zostaje stary
/// śpiewnik.
Future<PublishedSongsDb> openPublishedSongsDb(BundledDbAsset asset, {String? path}) async {
  if(path == null) throw ArgumentError.notNull('path');
  await copyBundledDbIfStale(asset, path);
  return PublishedSongsDb(NativeDatabase.createInBackground(File(path)));
}

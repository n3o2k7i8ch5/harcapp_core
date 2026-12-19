import '../../comm_classes/bundled_db/bundled_db_asset.dart';

export '../../comm_classes/bundled_db/bundled_db_asset.dart';

/// Plik bazy śpiewnika z assetów `harcapp_core` (budowany z YAML-i) — ten sam
/// w apce i na stronie.
BundledDbAsset publishedSongsAsset() => BundledDbAsset.bundled(
  dbPath: 'packages/harcapp_core/assets/songs/published_songs.db',
  versionPath: 'packages/harcapp_core/assets/songs/published_songs.version',
);

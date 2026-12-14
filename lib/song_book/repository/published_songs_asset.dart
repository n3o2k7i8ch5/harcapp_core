import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../source/published_songs_yaml.dart';
import 'published_song_rows.dart';

/// Skąd wgrać śpiewnik do bazy: plik generowany z YAML-i i jego wersja.
abstract class PublishedSongsAsset{

  /// Wersja śpiewnika. Inna niż wgrana — baza wgrywa śpiewnik od nowa.
  /// `null` — brak pliku: baza zostaje, jaka jest.
  Future<String?> version();

  /// Wiersze bazy z pliku.
  Future<PublishedSongRows> loadRows();

  /// Plik z assetów `harcapp_core` — ten sam w apce i na stronie.
  factory PublishedSongsAsset.bundled() = _BundledSongBookAsset;

  /// Śpiewnik z treści pliku — testy.
  factory PublishedSongsAsset.fromString(String hrcpsng) = _StringSongBookAsset;

}

class _BundledSongBookAsset implements PublishedSongsAsset{

  static const String _dir = 'packages/harcapp_core/assets/songs';

  @override
  Future<String?> version() async {
    try {
      return (await rootBundle.loadString('$_dir/published_songs.version', cache: false)).trim();
    } on FlutterError {
      return null;
    }
  }

  @override
  Future<PublishedSongRows> loadRows() async {
    // Bez pamięci podręcznej rootBundle — 5 MB śpiewnika nie ma po co
    // trzymać po wgraniu.
    final String hrcpsng = await rootBundle.loadString('$_dir/published_songs.hrcpsng', cache: false);
    // Na webie nie ma osobnego wątku: odczyt idzie kawałkami.
    return kIsWeb?
      PublishedSongRows.parseInSlices(hrcpsng):
      compute(PublishedSongRows.parse, hrcpsng);
  }

}

class _StringSongBookAsset implements PublishedSongsAsset{
  final String hrcpsng;
  _StringSongBookAsset(this.hrcpsng);
  @override
  Future<String?> version() async => PublishedSongsYaml.versionOf(hrcpsng);
  @override
  Future<PublishedSongRows> loadRows() async => PublishedSongRows.parse(hrcpsng);
}

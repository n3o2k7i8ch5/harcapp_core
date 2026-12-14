import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../source/song_book_source.dart';
import 'song_book_import.dart';

/// Skąd wgrać śpiewnik do bazy: plik generowany z YAML-i i jego wersja.
abstract class SongBookAsset{

  /// Wersja śpiewnika. Inna niż wgrana — baza wgrywa śpiewnik od nowa.
  /// `null` — brak pliku: baza zostaje, jaka jest.
  Future<String?> version();

  /// Wiersze bazy z pliku.
  Future<SongBookImport> load();

  /// Plik z assetów `harcapp_core` — ten sam w apce i na stronie.
  factory SongBookAsset.bundled() = _BundledSongBookAsset;

  /// Śpiewnik z treści pliku — testy.
  factory SongBookAsset.fromString(String hrcpsng) = _StringSongBookAsset;

}

class _BundledSongBookAsset implements SongBookAsset{

  static const String _dir = 'packages/harcapp_core/assets/songs';

  @override
  Future<String?> version() async {
    try {
      return (await rootBundle.loadString('$_dir/all_songs.version', cache: false)).trim();
    } on FlutterError {
      return null;
    }
  }

  @override
  Future<SongBookImport> load() async {
    // Bez pamięci podręcznej rootBundle — 5 MB śpiewnika nie ma po co
    // trzymać po wgraniu.
    final String hrcpsng = await rootBundle.loadString('$_dir/all_songs.hrcpsng', cache: false);
    // Na webie nie ma osobnego wątku: odczyt idzie kawałkami.
    return kIsWeb?
      SongBookImport.parseInSlices(hrcpsng):
      compute(SongBookImport.parse, hrcpsng);
  }

}

class _StringSongBookAsset implements SongBookAsset{
  final String hrcpsng;
  _StringSongBookAsset(this.hrcpsng);
  @override
  Future<String?> version() async => SongBookFiles.versionOf(hrcpsng);
  @override
  Future<SongBookImport> load() async => SongBookImport.parse(hrcpsng);
}

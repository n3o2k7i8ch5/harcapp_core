import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'published_songs_yaml.dart';

export 'published_songs_file.dart';

/// Skąd wziąć śpiewnik: plik `.hrcpsng` generowany z YAML-i i jego wersja.
/// Tylko treść pliku — co z nią zrobić, wie ten, kto czyta (baza apki,
/// strona).
abstract class PublishedSongsAsset{

  /// Wersja śpiewnika. Inna niż wgrana — baza wgrywa śpiewnik od nowa.
  /// `null` — brak pliku: baza zostaje, jaka jest.
  Future<String?> version();

  /// Treść pliku (do odczytu: [publishedSongEntriesOf]).
  Future<String> load();

  /// Plik z assetów `harcapp_core` — ten sam w apce i na stronie.
  factory PublishedSongsAsset.bundled() = _BundledPublishedSongsAsset;

  /// Śpiewnik z treści pliku — testy.
  factory PublishedSongsAsset.fromString(String hrcpsng) = _StringPublishedSongsAsset;

}

class _BundledPublishedSongsAsset implements PublishedSongsAsset{

  static const String _dir = 'packages/harcapp_core/assets/songs';

  @override
  Future<String?> version() async {
    try {
      return (await rootBundle.loadString('$_dir/published_songs.version', cache: false)).trim();
    } on FlutterError {
      return null;
    }
  }

  // Bez pamięci podręcznej rootBundle — 5 MB śpiewnika nie ma po co trzymać
  // po odczycie.
  @override
  Future<String> load() => rootBundle.loadString('$_dir/published_songs.hrcpsng', cache: false);

}

class _StringPublishedSongsAsset implements PublishedSongsAsset{
  final String hrcpsng;
  _StringPublishedSongsAsset(this.hrcpsng);
  @override
  Future<String?> version() async => PublishedSongsYaml.versionOf(hrcpsng);
  @override
  Future<String> load() async => hrcpsng;
}

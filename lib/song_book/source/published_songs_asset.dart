import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Plik bazy śpiewnika z assetów (budowany z YAML-i) i jego wersja.
abstract class PublishedSongsAsset{

  /// Wersja śpiewnika. Inna niż w kopii apki — apka podmienia kopię.
  /// `null` — brak pliku wersji: kopia zostaje, jaka jest.
  Future<String?> version();

  /// Bajty pliku bazy.
  Future<Uint8List> load();

  /// Plik z assetów `harcapp_core` — ten sam w apce i na stronie.
  factory PublishedSongsAsset.bundled() = _BundledPublishedSongsAsset;

  /// Śpiewnik z bajtów pliku bazy — testy.
  factory PublishedSongsAsset.fromBytes(Uint8List bytes, {required String version}) = _BytesPublishedSongsAsset;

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

  @override
  Future<Uint8List> load() async {
    final ByteData data = await rootBundle.load('$_dir/published_songs.db');
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  }

}

class _BytesPublishedSongsAsset implements PublishedSongsAsset{
  final Uint8List bytes;
  final String _version;
  _BytesPublishedSongsAsset(this.bytes, {required String version}): _version = version;
  @override
  Future<String?> version() async => _version;
  @override
  Future<Uint8List> load() async => bytes;
}

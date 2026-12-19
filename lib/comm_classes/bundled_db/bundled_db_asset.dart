import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Plik gotowej bazy SQLite w assetach (budowany generatorem) i jego wersja
/// w pliku obok. Wspólne dla baz tylko do odczytu: śpiewnika i sprawności.
abstract class BundledDbAsset{

  /// Wersja bazy. Inna niż w kopii apki — apka podmienia kopię.
  /// `null` — brak pliku wersji: kopia zostaje, jaka jest.
  Future<String?> version();

  /// Bajty pliku bazy.
  Future<Uint8List> load();

  /// Plik [dbPath] i wersja [versionPath] z assetów (np.
  /// `packages/harcapp_core/assets/songs/published_songs.db`).
  factory BundledDbAsset.bundled({required String dbPath, required String versionPath}) = _BundledDbAsset;

  /// Baza z bajtów pliku — testy.
  factory BundledDbAsset.fromBytes(Uint8List bytes, {required String version}) = _BytesDbAsset;

}

class _BundledDbAsset implements BundledDbAsset{

  final String dbPath;
  final String versionPath;

  _BundledDbAsset({required this.dbPath, required this.versionPath});

  @override
  Future<String?> version() async {
    try {
      return (await rootBundle.loadString(versionPath, cache: false)).trim();
    } on FlutterError {
      return null;
    }
  }

  @override
  Future<Uint8List> load() async {
    final ByteData data = await rootBundle.load(dbPath);
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  }

}

class _BytesDbAsset implements BundledDbAsset{

  final Uint8List bytes;
  final String _version;

  _BytesDbAsset(this.bytes, {required String version}): _version = version;

  @override
  Future<String?> version() async => _version;

  @override
  Future<Uint8List> load() async => bytes;

}

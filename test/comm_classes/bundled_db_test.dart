import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/comm_classes/bundled_db/bundled_db_asset.dart';
import 'package:harcapp_core/comm_classes/bundled_db/bundled_db_copy.dart';
import 'package:harcapp_core/comm_classes/bundled_db/bundled_db_file.dart';
import 'package:sqlite3/sqlite3.dart';

/// Baza z assetów; liczy kopiowania.
class _CountingAsset implements BundledDbAsset{
  final Uint8List bytes;
  String? currentVersion;
  int loads = 0;
  _CountingAsset(this.bytes, this.currentVersion);
  @override
  Future<String?> version() async => currentVersion;
  @override
  Future<Uint8List> load() async { loads++; return bytes; }
}

void main(){

  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('bundled_db_'));
  tearDown(() => tmp.deleteSync(recursive: true));

  group('copyBundledDbIfStale', (){
    test('kopiuje brakujący plik, po zmianie wersji, poza tym nie', () async {
      final _CountingAsset asset = _CountingAsset(Uint8List.fromList([1, 2, 3]), 'v1');
      final String path = '${tmp.path}/db';

      await copyBundledDbIfStale(asset, path);
      await copyBundledDbIfStale(asset, path);
      expect(asset.loads, 1);
      expect(File(path).readAsBytesSync(), [1, 2, 3]);
      expect(File('$path.version').readAsStringSync(), 'v1');

      asset.currentVersion = 'v2';
      await copyBundledDbIfStale(asset, path);
      expect(asset.loads, 2);
      expect(tmp.listSync().where((f) => f.path.endsWith('.tmp')), isEmpty);
    });

    test('bez pliku wersji: zostawia kopię, ale brakujący plik kopiuje', () async {
      final _CountingAsset asset = _CountingAsset(Uint8List.fromList([1]), null);
      final String path = '${tmp.path}/db';

      await copyBundledDbIfStale(asset, path);
      expect(asset.loads, 1);
      expect(File('$path.version').existsSync(), isFalse);
      await copyBundledDbIfStale(asset, path);
      expect(asset.loads, 1);
    });
  });

  group('BundledDbFile', (){
    late BundledDbFile file;
    setUp(() => file = BundledDbFile(
      dbPath: '${tmp.path}/out.db',
      versionPath: '${tmp.path}/out.version',
      infoTable: 'info',
    ));

    Future<void> Function(String) buildWith(List<String> values, {String column = 'v', int schema = 1}) => (String path) async {
      final Database db = sqlite3.open(path);
      try {
        db.execute('PRAGMA user_version = $schema');
        db.execute('CREATE TABLE info (key TEXT PRIMARY KEY, value TEXT NOT NULL)');
        db.execute('CREATE TABLE t ($column TEXT)');
        for(final String value in values) db.execute('INSERT INTO t VALUES (?)', [value]);
      } finally {
        db.close();
      }
    };

    test('podmienia plik tylko po zmianie danych albo schematu', () async {
      expect(await file.update(buildWith(['a', 'b'])), isTrue);
      final String? version = file.versionIn();
      expect(File(file.versionPath).readAsStringSync().trim(), version);

      expect(await file.update(buildWith(['a', 'b'])), isFalse);
      expect(await file.isUpToDate(buildWith(['a', 'b'])), isTrue);

      expect(await file.isUpToDate(buildWith(['a', 'c'])), isFalse);
      expect(await file.isUpToDate(buildWith(['a', 'b'], column: 'w')), isFalse);
      expect(await file.isUpToDate(buildWith(['a', 'b'], schema: 2)), isFalse);
      expect(file.versionIn(), version);

      expect(await file.update(buildWith(['a', 'c'])), isTrue);
      expect(file.versionIn(), isNot(version));
      expect(tmp.listSync().where((f) => f.path.endsWith('.tmp')), isEmpty);
    });
  });
}

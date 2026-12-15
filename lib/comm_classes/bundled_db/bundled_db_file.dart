import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:sqlite3/sqlite3.dart';

/// Plik gotowej bazy SQLite na dysku — po stronie generatorów (śpiewnik,
/// sprawności). Wersja bazy to skrót jej zawartości: struktury tabel
/// i wszystkich wierszy. Zmienia się przy każdej zmianie, która trafia do
/// pliku — danych, schematu, sposobu importu — i tylko wtedy.
///
/// Wersja siedzi w pliku bazy (tabela [infoTable], klucz [versionKey]) i w
/// pliku obok ([versionPath]), z którego apka czyta ją bez otwierania bazy.
///
/// Bez Fluttera, ale z `dart:io` — nie na webie.
class BundledDbFile{

  static const String versionKey = 'version';

  final String dbPath;
  final String versionPath;
  final String infoTable;

  const BundledDbFile({required this.dbPath, required this.versionPath, required this.infoTable});

  /// Buduje bazę przez [build] (do pliku obok) i podmienia [dbPath] tylko,
  /// gdy zawartość się zmieniła albo [force] — każdy zapis to nowy obiekt
  /// w LFS. Zwraca, czy podmienił.
  Future<bool> update(Future<void> Function(String path) build, {bool force = false}) async {
    final String tmpPath = '$dbPath.tmp';
    final String version = await _buildWithVersion(build, tmpPath);
    if(!force && isAt(version)){
      File(tmpPath).deleteSync();
      return false;
    }
    File(tmpPath).renameSync(dbPath);
    File(versionPath).writeAsStringSync('$version\n');
    return true;
  }

  /// Czy [dbPath] i [versionPath] zgadzają się z tym, co zbudowałby [build].
  Future<bool> isUpToDate(Future<void> Function(String path) build) async {
    final String tmpPath = '$dbPath.tmp';
    try {
      return isAt(await _buildWithVersion(build, tmpPath));
    } finally {
      final File tmp = File(tmpPath);
      if(tmp.existsSync()) tmp.deleteSync();
    }
  }

  /// Czy plik bazy i plik wersji mają wersję [version].
  bool isAt(String version){
    final File versionFile = File(versionPath);
    return versionIn() == version &&
        versionFile.existsSync() && versionFile.readAsStringSync().trim() == version;
  }

  /// Wersja zapisana w pliku bazy. `null`, gdy pliku nie ma albo to nie ta
  /// baza (np. wskaźnik LFS bez pobranego pliku).
  String? versionIn() => readVersion(dbPath, infoTable: infoTable);

  /// Wersja zapisana w pliku bazy [path] — jak [versionIn].
  static String? readVersion(String path, {required String infoTable}){
    if(!File(path).existsSync()) return null;
    try {
      final Database db = sqlite3.open(path, mode: OpenMode.readOnly);
      try {
        final ResultSet rows = db.select('SELECT value FROM "$infoTable" WHERE key = ?', [versionKey]);
        return rows.isEmpty? null: rows.first['value'] as String;
      } finally {
        db.close();
      }
    } on SqliteException {
      return null;
    }
  }

  /// Skrót zawartości bazy: struktury i wierszy wszystkich tabel poza
  /// [infoTable] (w której siedzi sama wersja).
  static String contentVersionOf(Database db, {required String infoTable}){
    final StringBuffer content = StringBuffer();
    void add(Object? value) => content.writeln(jsonEncode(value));

    final ResultSet entities = db.select(
      "SELECT type, name, sql FROM sqlite_master WHERE name NOT LIKE 'sqlite_%' ORDER BY type, name"
    );
    for(final Row entity in entities)
      add([entity['type'], entity['name'], entity['sql']]);
    for(final Row entity in entities){
      final String name = entity['name'] as String;
      if(entity['type'] != 'table' || name == infoTable) continue;
      for(final Row row in db.select('SELECT * FROM "$name" ORDER BY rowid'))
        add([for(final Object? value in row.values) value is List<int>? base64Encode(value): value]);
    }
    return sha256.convert(utf8.encode(content.toString())).toString().substring(0, 16);
  }

  /// [build] do [path], potem wersja z zawartości wpisana do bazy i VACUUM.
  Future<String> _buildWithVersion(Future<void> Function(String path) build, String path) async {
    final File file = File(path);
    if(file.existsSync()) file.deleteSync();
    file.parent.createSync(recursive: true);
    try {
      await build(path);
      final Database db = sqlite3.open(path);
      try {
        final String version = contentVersionOf(db, infoTable: infoTable);
        db.execute('INSERT OR REPLACE INTO "$infoTable" (key, value) VALUES (?, ?)', [versionKey, version]);
        db.execute('VACUUM');
        return version;
      } finally {
        db.close();
      }
    } on Object {
      if(file.existsSync()) file.deleteSync();
      rethrow;
    }
  }

}

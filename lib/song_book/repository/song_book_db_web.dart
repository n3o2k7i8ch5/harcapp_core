import 'package:drift/drift.dart';
import 'package:drift/wasm.dart';
import 'package:sqlite3/wasm.dart';

/// Baza śpiewnika w przeglądarce: SQLite w WebAssembly (`web/sqlite3.wasm`),
/// w pamięci. Powstaje przy każdym wejściu na stronę z aktualnego śpiewnika —
/// strona i tak trzyma go całego u siebie, a stary śpiewnik nie ma gdzie
/// przetrwać.
QueryExecutor openSongBookConnection() => LazyDatabase(() async {
  final WasmSqlite3 sqlite3 = await WasmSqlite3.loadFromUrl(Uri.parse('sqlite3.wasm'));
  sqlite3.registerVirtualFileSystem(InMemoryFileSystem(), makeDefault: true);
  return WasmDatabase.inMemory(sqlite3);
});

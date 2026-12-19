import 'package:drift/wasm.dart';
import 'package:sqlite3/wasm.dart';
import 'package:typed_data/typed_buffers.dart';
import 'package:web/web.dart' as web;

import '../published_songs_asset.dart';
import 'published_songs_db.dart';

/// Baza śpiewnika w przeglądarce: plik z assetów otwarty w pamięci przez
/// SQLite w WebAssembly (`web/sqlite3.wasm`). Przy każdym wejściu na stronę
/// aktualny — strona nie trzyma kopii.
Future<PublishedSongsDb> openPublishedSongsDb(BundledDbAsset asset, {String? path}) async {
  const String file = '/published_songs.db';
  final WasmSqlite3 sqlite3 = await WasmSqlite3.loadFromUrl(_sqlite3WasmUrl(web.document.baseURI));
  final InMemoryFileSystem fs = InMemoryFileSystem();
  fs.fileData[file] = Uint8Buffer()..addAll(await asset.load());
  sqlite3.registerVirtualFileSystem(fs, makeDefault: true);
  return PublishedSongsDb(WasmDatabase(sqlite3: sqlite3, path: file));
}

/// Adres `sqlite3.wasm` względem korzenia strony ([baseUri] — `<base href>`
/// strony), nie bieżącego adresu: wejście wprost na `/song_book/<piosenka>`
/// szukałoby go pod `/song_book/sqlite3.wasm`. Działa też dla strony pod
/// podkatalogiem (`<base href="/podkatalog/">`).
Uri _sqlite3WasmUrl(String baseUri) => Uri.parse(baseUri).resolve('sqlite3.wasm');

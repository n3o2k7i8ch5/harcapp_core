// Tylko apka (pliki, natywny SQLite) — strona piosenek własnych nie ma.

import 'dart:io';

import 'package:drift/native.dart';
import 'package:sqlite3/sqlite3.dart';

import 'own_songs_db.dart';

/// Baza piosenek własnych w pliku [path]; zakłada go, gdy go nie ma. Jedyne
/// połączenie, które pisze — w głównym wątku apki (zapytania idą w tle).
Future<OwnSongsDb> openOwnSongsDb(String path) async =>
    OwnSongsDb(NativeDatabase.createInBackground(File(path), setup: _setUpWriter));

/// Baza w pliku [path] tylko do odczytu — dla innego wątku (synchronizacja),
/// gdy główny wątek może pisać. Nie zakłada ani nie migruje pliku (robi to
/// [openOwnSongsDb] w głównym wątku); gdy pliku nie ma — błąd. Działa
/// w wołającym wątku.
Future<OwnSongsDb> openOwnSongsDbReadOnly(String path) async => OwnSongsDb(NativeDatabase.opened(
  sqlite3.open(path, mode: OpenMode.readOnly),
  setup: _setUpReader,
  enableMigrations: false,
));

// Ustawiane jako pierwsze: od tej chwili żadne zapytanie tego połączenia
// (także zmiana trybu dziennika) nie kończy się od razu błędem na zajętej
// bazie, tylko czeka na drugie połączenie do 5 s.
const String _busyTimeout = 'PRAGMA busy_timeout = 5000';

/// Dziennik WAL: czytający z innego wątku nie czeka na piszącego i na
/// odwrót. Tryb zostaje zapisany w pliku bazy, więc wystarczy, że ustawia go
/// piszący.
void _setUpWriter(Database db){
  db.execute(_busyTimeout);
  db.execute('PRAGMA journal_mode = WAL');
}

void _setUpReader(Database db) => db.execute(_busyTimeout);

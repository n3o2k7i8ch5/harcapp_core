// Tylko apka (pliki, natywny SQLite) — strona piosenek własnych nie ma.

import 'dart:io';

import 'package:drift/native.dart';
import 'package:sqlite3/sqlite3.dart';

import 'own_songs_db.dart';

/// Baza piosenek własnych w pliku [path]; zakłada go, gdy go nie ma. Jedyne
/// połączenie, które pisze — w głównym wątku apki (zapytania idą w tle).
Future<OwnSongsDb> openOwnSongsDb(String path) async =>
    OwnSongsDb(NativeDatabase.createInBackground(File(path), setup: _setUpWriter));

/// Baza piosenek własnych w pliku [path] tylko do odczytu — dla innego
/// wątku (synchronizacja), gdy główny wątek może akurat pisać. Pliku nie
/// zakłada ani nie migruje: założył go i podniósł do bieżącego schematu
/// główny wątek ([openOwnSongsDb]); gdy pliku nie ma — błąd. Połączenie
/// działa w wołającym wątku, bez kolejnego w tle.
Future<OwnSongsDb> openOwnSongsDbReadOnly(String path) async => OwnSongsDb(NativeDatabase.opened(
  sqlite3.open(path, mode: OpenMode.readOnly),
  setup: _setUpReader,
  enableMigrations: false,
));

// Czekanie na blokadę drugiego połączenia najpierw: od tej chwili żadne
// zapytanie tego połączenia — także zmiana trybu dziennika — nie padnie
// od razu na zajętej bazie.
const String _busyTimeout = 'PRAGMA busy_timeout = 5000';

/// Dziennik WAL: czytający z innego wątku nie czeka na piszącego i na
/// odwrót. Tryb zostaje zapisany w pliku bazy, więc wystarczy, że ustawia go
/// piszący.
void _setUpWriter(Database db){
  db.execute(_busyTimeout);
  db.execute('PRAGMA journal_mode = WAL');
}

void _setUpReader(Database db) => db.execute(_busyTimeout);

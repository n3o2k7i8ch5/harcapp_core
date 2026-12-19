import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/song_book/own_songs/db/own_songs_db.dart';

/// Baza piosenek własnych w pamięci z JSON-ami [songJsons] (id → JSON).
Future<OwnSongsDb> ownSongsDbInMemory([Map<String, String> songJsons = const {}]) async {
  final OwnSongsDb db = OwnSongsDb(NativeDatabase.memory());
  await db.writeSongJsons(songJsons);
  return db;
}

/// Wszystkie JSON-y w bazie, także zepsute: id → JSON.
Future<Map<String, String>> allOwnSongJsons(OwnSongsDb db) async => {
  for(final row in await db.select(db.ownSongJsons).get()) row.id: row.songJson,
};

/// Indeks [db] zgodny z JSON-ami: piosenki [ids] — i tylko one — są w tabeli
/// piosenek, w indeksie i w indeksie szukania, a części i osoby są tylko ich
/// (kaskada kluczy obcych działa).
Future<void> expectIndexed(OwnSongsDb db, Set<String> ids, {String? reason}) async {
  final SongTables t = db.songTables;
  expect({for(final row in await db.select(t.songs).get()) row.id}, ids, reason: reason);
  expect({for(final row in await db.select(t.songIndex).get()) row.songId}, ids, reason: reason);
  expect({for(final row in await db.select(t.songParts).get()) row.songId}.difference(ids), isEmpty, reason: reason);
  expect({for(final row in await db.select(t.songContributors).get()) row.songId}.difference(ids), isEmpty, reason: reason);
  expect({
    for(final row in await db.customSelect('SELECT DISTINCT song_id FROM ${SongTables.searchTable}').get())
      row.read<String>('song_id'),
  }, ids, reason: reason);
}

/// Każdy kolejny zapis kodu w [db] (wstawienie, usunięcie) kończy się błędem,
/// aż do [allowOwnSongWrites].
Future<void> failOwnSongWrites(OwnSongsDb db) async {
  for(final event in ['INSERT', 'DELETE'])
    await db.customStatement(
      'CREATE TRIGGER fail_${event.toLowerCase()} BEFORE $event ON own_song_codes'
      " BEGIN SELECT RAISE(ABORT, 'zapis nieudany'); END",
    );
}

Future<void> allowOwnSongWrites(OwnSongsDb db) async {
  for(final event in ['insert', 'delete'])
    await db.customStatement('DROP TRIGGER fail_$event');
}

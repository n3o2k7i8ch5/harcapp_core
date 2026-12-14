import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

/// Baza śpiewnika w pliku na urządzeniu — zostaje między uruchomieniami,
/// a śpiewnik wgrywa się do niej od nowa tylko po zmianie wersji.
QueryExecutor openSongBookConnection() => driftDatabase(name: 'song_book');

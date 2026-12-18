import 'dart:convert';

import '../song.dart';

// JSON piosenki: mapa piosenki (`Song.toMap`) w JSON — format wymiany, jak
// w `.hrcpsng`, przed kompresją do kodu QR (`SongShareCode`) i w
// synchronizacji. Tak piosenka własna leży w bazie (`OwnSongsDb`) i tak idzie
// na serwer (klucz `code` — nazwa z protokołu).

/// JSON piosenki [song] ([Song.toMap] w JSON). Zawsze w starym formacie
/// ([Song.inLines]): piosenki własne synchronizują się ze starszymi apkami,
/// które formatu `syl` nie znają.
String songToJson(Song song) => jsonEncode(song.inLines.toMap());

/// Piosenka własna [id] z JSON-a. Stare formaty podnosi kodek
/// ([Song.fromMap]). Rzuca, gdy JSON nie jest piosenką (zły JSON, nie mapa,
/// złe pola) albo [id] ma przedrostek śpiewnika ([checkOwnSongId]).
Song ownSongFromJson(String id, String json){
  checkOwnSongId(id);
  return switch(jsonDecode(json)){
    final Map map => Song.fromMap(id, map),
    final other => throw FormatException('ownSongFromJson: JSON piosenki to nie mapa: ${other.runtimeType}'),
  };
}

/// Id własnej piosenki nie może mieć przedrostka śpiewnika — inaczej
/// zasłoniłaby piosenkę śpiewnika o tym samym id.
void checkOwnSongId(String id){
  if(SongPool.ofId(id) != SongPool.own)
    throw ArgumentError.value(id, 'id', 'checkOwnSongId: Id własnej piosenki z przedrostkiem śpiewnika');
}

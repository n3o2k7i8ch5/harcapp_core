import 'dart:convert';

import '../song.dart';

// Kod piosenki własnej: mapa piosenki (`Song.toMap`) w JSON — format
// wymiany, jak w `.hrcpsng`, w kodzie QR i w synchronizacji. Tak leży
// w bazie własnych (`OwnSongsDb`) i tak idzie na serwer.

/// Kod piosenki [song] ([Song.toMap] w JSON). Zawsze w starym formacie
/// ([Song.inLines]): piosenki własne synchronizują się ze starszymi apkami,
/// które formatu `syl` nie znają.
String ownSongCode(Song song) => jsonEncode(song.inLines.toMap());

/// Piosenka własna [id] z kodu. Stare formaty podnosi kodek
/// ([Song.fromMap]). Rzuca, gdy kod nie jest piosenką (zły JSON, nie mapa,
/// złe pola) albo [id] ma przedrostek śpiewnika ([checkOwnSongId]).
Song ownSongFromCode(String id, String code){
  checkOwnSongId(id);
  return switch(jsonDecode(code)){
    final Map map => Song.fromMap(id, map),
    final other => throw FormatException('ownSongFromCode: Kod piosenki to nie mapa: ${other.runtimeType}'),
  };
}

/// Id własnej piosenki nie może mieć przedrostka śpiewnika — inaczej
/// zasłoniłaby piosenkę śpiewnika o tym samym id.
void checkOwnSongId(String id){
  if(SongPool.ofId(id) != SongPool.own)
    throw ArgumentError.value(id, 'id', 'checkOwnSongId: Id własnej piosenki z przedrostkiem śpiewnika');
}

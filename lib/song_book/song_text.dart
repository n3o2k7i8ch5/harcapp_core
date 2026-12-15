// Bez Fluttera: z tego liczy treść piosenki także generator śpiewnika.

import 'dart:math';

import 'song_element.dart';
import 'song_map_keys.dart';

/// Część piosenki `(tekst, chwyty, czy refren)`, tekst i chwyty dopełnione
/// pustymi liniami do tej samej liczby linii — chwyty stoją linia w linię
/// z tekstem.
(String, String, bool) paddedSongPart(String text, String chords, bool isRefren){
  final int textLines = '\n'.allMatches(text).length;
  final int chordsLines = '\n'.allMatches(chords).length;
  return (
    text + '\n'*max(0, chordsLines - textLines),
    chords + '\n'*max(0, textLines - chordsLines),
    isRefren,
  );
}

/// Części piosenki z mapy JSON (jak w `.hrcpsng`), w kolejności śpiewania
/// ([paddedSongPart]). Refren wstawiony tyle razy, ile razy go śpiewa się
/// w danym miejscu.
List<(String, String, bool)> songPartsOf(Map songMap) {

  SongElement? refren;
  if (songMap.containsKey(SongKeys.PARAM_REFREN)) {
    Map refrenMap = songMap[SongKeys.PARAM_REFREN];
    refren = SongElement(refrenMap['text'], refrenMap['chords'], true);
  }

  List<dynamic> partsMapList = songMap[SongKeys.PARAM_PARTS]??[];

  List<(String, String, bool)> result = [];

  for (Map partMap in partsMapList) {
    if (partMap.containsKey('refren'))
      for (int i = 0; i < partMap['refren']; i++)
        result.add(paddedSongPart(refren!.getText(withTabs: true), refren.chords, true));
    else {
      String text = partMap['text'];
      if(partMap['shift'] == true)
        text = kSongTabChar + text.replaceAll('\n', '\n${kSongTabChar}');
      result.add(paddedSongPart(text, partMap['chords'], false));
    }
  }

  return result;
}

/// Tekst piosenki: części i całość tak, jak pokazuje ją apka — części
/// rozdzielone pustą linią, chwyty linia w linię z tekstem (bez transpozycji).
/// Sam tekst, bez metadanych — pełna treść to `SongContent`.
class SongText{

  /// Części w kolejności śpiewania ([paddedSongPart]).
  final List<(String, String, bool)> parts;
  final String text;
  final String chords;

  SongText.fromParts(this.parts):
    text = parts.map((part) => part.$1).join('\n\n').replaceAll('\t', kSongTabChar),
    chords = parts.map((part) => part.$2).join('\n\n');

  /// Tekst z mapy piosenki (jak w `.hrcpsng`).
  SongText.fromSongMap(Map songMap): this.fromParts(songPartsOf(songMap));

  /// Chwyty bez samych odstępów i pustych linii.
  late final bool hasChords = chords.trim().isNotEmpty;

}

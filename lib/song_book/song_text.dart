// Bez Fluttera: z tego liczy treść piosenki także generator śpiewnika.

import 'song_element.dart';
import 'song_map_keys.dart';

/// Części piosenki z mapy JSON (jak w `.hrcpsng`), w kolejności śpiewania:
/// `(tekst, chwyty, czy refren)`. Refren wstawiony tyle razy, ile razy go
/// śpiewa się w danym miejscu; tekst i chwyty części mają tyle samo linii.
List<(String, String, bool)> songPartsOf(Map songMap) {

  SongElement? refren;
  if (songMap.containsKey(kSongRefrenKey)) {
    Map refrenMap = songMap[kSongRefrenKey];
    refren = SongElement(refrenMap['text'], refrenMap['chords'], true);
  }

  List<dynamic> partsMapList = songMap[kSongPartsKey]??[];

  List<(String, String, bool)> result = [];

  for (Map partMap in partsMapList) {
    if (partMap.containsKey('refren'))
      for (int i = 0; i < partMap['refren']; i++) {
        String text = refren!.getText(withTabs: true);
        String chords = refren.chords;

        int textLines = text.split('\n').length;
        int chordsLines = chords.split('\n').length;
        for(int j=0; j<chordsLines-textLines; j++)
          text += '\n';
        for(int j=0; j<textLines-chordsLines; j++)
          chords += '\n';

        result.add((text, chords, true));
      }
    else {

      String text = partMap['text'];
      if(partMap['shift'] == true)
        text = kSongTabChar + text.replaceAll('\n', '\n${kSongTabChar}');

      String chords = partMap['chords'];

      int textLines = text.split('\n').length;
      int chordsLines = chords.split('\n').length;
      for(int j=0; j < chordsLines - textLines; j++)
        text += '\n';
      for(int j=0; j < textLines - chordsLines; j++)
        chords += '\n';

      result.add((text, chords, false));
    }
  }

  return result;
}

/// Tekst piosenki: części i całość tak, jak pokazuje ją apka — części
/// rozdzielone pustą linią, chwyty linia w linię z tekstem (bez transpozycji).
/// Sam tekst, bez metadanych — pełna treść to `SongContent`.
class SongText{

  /// Części w kolejności śpiewania — jak [songPartsOf].
  final List<(String, String, bool)> parts;
  final String text;
  final String chords;
  final bool hasChords;

  const SongText({required this.parts, required this.text, required this.chords, required this.hasChords});

  static const SongText empty = SongText(parts: [], text: '', chords: '', hasChords: false);

  /// Tekst z mapy piosenki (jak w `.hrcpsng`).
  factory SongText.fromSongMap(Map songMap){
    final List<(String, String, bool)> parts = songPartsOf(songMap);
    String text = '';
    String chords = '';
    bool hasChords = false;

    for(final (partText, partChords, _) in parts){
      text += '$partText\n\n';
      chords += '$partChords\n\n';
      if(!hasChords && partChords.replaceAll('\n', '').isNotEmpty)
        hasChords = true;
    }

    if(text.isNotEmpty)
      text = text.substring(0, text.length - 2).replaceAll('\t', kSongTabChar);
    if(chords.isNotEmpty)
      chords = chords.substring(0, chords.length - 2);

    return SongText(parts: parts, text: text, chords: chords, hasChords: hasChords);
  }

}

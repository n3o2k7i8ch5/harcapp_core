// Bez Fluttera. Id piosenki to przedrostek puli ([SongPool.idPrefix]) i nazwa
// pliku — tu nazwa pliku z tytułu.
import 'package:harcapp_core/comm_classes/text_utils.dart';

import 'song_pool.dart';

/// Nazwa pliku z tytułu piosenki.
String filenameFromTitle(String title) => remPolChars(title).trim()
      .replaceAll(":", "_")
      .replaceAll('-', '_')
      .replaceAll('/', '_')
      .replaceAll(' ', '_')
      .replaceAll(RegExp(r"_+"), "_")
      .replaceAll(RegExp(r"[^\p{L}\p{N}_]", unicode: true), '');

/// Id oficjalnej piosenki o tym tytule — dla piosenki, która przyszła
/// bez id.
String officialIdFromTitle(String title) => SongPool.official.idPrefix + filenameFromTitle(title);

/// Nazwa pliku piosenki: tytuł, z wykonawcami po `@` — gdy [withPerformer]
/// i są (niepuści).
String songFileName(String title, List<String> performers, {required bool withPerformer}){
  final String name = filenameFromTitle(title);
  if(!withPerformer || performers.isEmpty || performers[0].isEmpty)
    return name;
  return name + '@' + performers.map((performer) => simplifyString(performer)).join('&');
}

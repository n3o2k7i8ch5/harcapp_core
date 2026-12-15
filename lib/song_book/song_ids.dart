// Bez Fluttera.
import 'package:harcapp_core/comm_classes/text_utils.dart';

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
String officialIdFromTitle(String title) => 'o!_${filenameFromTitle(title)}';

import 'dart:convert';
import 'dart:typed_data';

import 'package:qr/qr.dart';

import 'cm_compressor.dart';
import 'qr_alphanumeric.dart';
import 'song_share_dictionary.dart';

/// Kod piosenki do przekazania kodem QR: możliwie krótki tekst, z którego
/// druga harcappka odtworzy piosenkę.
///
/// Trzy kroki, każdy coś urywa:
/// 1. JSON piosenki bez pól o wartościach domyślnych, w stałej kolejności
///    kluczy (tej samej co w słowniku kompresora).
/// 2. Kompresja [CmCompressor] ze słownikiem typowych piosenek — ok. 2× lepiej
///    niż deflate, ok. 4× mniej niż sam JSON.
/// 3. Zapis w alfabecie trybu alfanumerycznego QR zamiast base64 — kolejne
///    ~25% mniej modułów kodu.
///
/// Kod zaczyna się od [prefix], który wyznacza wersję formatu. Zmiana modelu
/// albo słownika = nowa wersja (nowy prefiks), a stara ścieżka dekodowania
/// zostaje, żeby kody ze starszych aplikacji dalej działały.
class SongShareCode{

  static const String prefix = 'H1';

  // Nazwy pól wpisane wprost (nie z SongKeys): to część zamrożonego formatu.
  static const List<String> _keyOrder = [
    'title',
    'hid_titles',
    'origins',
    'text_authors',
    'composers',
    'performers',
    'release_date',
    'show_rel_date_month',
    'show_rel_date_day',
    'yt_video_id',
    'add_pers',
    'contributor_data',
    'tags',
    'based_on_song_id',
    'refren',
    'parts',
  ];

  /// Pola pomijane, gdy mają wartość domyślną; przy dekodowaniu wracają.
  static const Map<String, Object?> _defaults = {
    'hid_titles': <Object?>[],
    'text_authors': <Object?>[],
    'composers': <Object?>[],
    'performers': <Object?>[],
    'release_date': null,
    'show_rel_date_month': true,
    'show_rel_date_day': true,
    'yt_video_id': null,
    'add_pers': <Object?>[],
    'contributor_data': null,
    'tags': <Object?>[],
  };

  static final CmCompressor _compressor = CmCompressor(
      Uint8List.fromList(utf8.encode(songShareDictionary))
  );

  /// Mapa piosenki → JSON gotowy do kompresji (krok 1).
  static String canonicalJson(Map song){
    final result = <String, Object?>{};
    final rest = <String, Object?>{};
    for(final key in _keyOrder)
      if(song.containsKey(key)) result[key] = song[key];
    for(final entry in song.entries)
      if(!_keyOrder.contains(entry.key)) rest[entry.key as String] = entry.value;
    result.addAll(rest);
    result.removeWhere((key, value) =>
        _defaults.containsKey(key) && jsonEncode(_defaults[key]) == jsonEncode(value));
    return jsonEncode(result);
  }

  /// Mapa piosenki (bez id, jak `Song.toLegacyMap` — kod czytają też starsze
  /// apki) → kod.
  ///
  /// Trwa rząd dziesiątek–setek milisekund i zajmuje kilkanaście MB: w
  /// aplikacji wołać poza wątkiem UI (`Isolate.run`).
  static String encode(Map song){
    final bytes = Uint8List.fromList(utf8.encode(canonicalJson(song)));
    return prefix + QrAlphanumeric.encode(_compressor.compress(bytes));
  }

  /// Kod → mapa piosenki. Przyjmuje też stary format (base64 JSON-a).
  ///
  /// Rzuca [FormatException], gdy to nie jest kod piosenki.
  static Map<String, dynamic> decode(String shareCode){
    shareCode = shareCode.trim();
    final Object? json;
    try {
      if (shareCode.startsWith(prefix)) {
        final bytes = _compressor.decompress(QrAlphanumeric.decode(shareCode.substring(prefix.length)));
        json = jsonDecode(utf8.decode(bytes));
      } else {
        json = jsonDecode(utf8.decode(base64.decode(shareCode)));
      }
    } on FormatException {
      rethrow;
    } catch (e) {
      throw FormatException('To nie jest kod piosenki: $e');
    }

    if(json is! Map<String, dynamic> || json['title'] is! String)
      throw const FormatException('To nie jest kod piosenki.');

    for(final entry in _defaults.entries)
      json.putIfAbsent(entry.key, () => entry.value is List ? <dynamic>[] : entry.value);
    return json;
  }

  /// Kod QR w trybie alfanumerycznym, najmniejszej wersji, w której kod się
  /// mieści. `null`, gdy kod nie mieści się nawet w największym QR.
  static QrCode? qrCode(String shareCode, {int errorCorrectLevel = QrErrorCorrectLevel.L}){
    for(int version = 1; version <= 40; version++){
      final qr = QrCode(version, errorCorrectLevel)..addAlphaNumeric(shareCode);
      try{
        // Zbyt mała wersja rzuca już przy układaniu danych, przed maskowaniem.
        QrImage(qr);
        return qr;
      } on InputTooLongException{
        continue;
      }
    }
    return null;
  }

}

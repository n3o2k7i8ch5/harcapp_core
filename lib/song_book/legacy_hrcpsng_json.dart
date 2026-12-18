// Stary `.hrcpsng`: jeden JSON
// `{"official": {<id>: {"song": {...}, "index": n}}, "conf": {...}}`.
//
// TYMCZASOWE — tylko odczyt, zapisu tego formatu już nie ma. Jedyne miejsce,
// które ten format rozumie; `HrcpsngFile.decode` woła je, gdy pierwszy znak
// pliku to `{`.
//
// Usunąć, gdy:
// (a) nie ma otwartego przebiegu piosenkomatu sprzed zipa — własne pliki
//     (`candidates-*`, `final-*`) piosenkomat przepisuje na zip przy
//     `review --push`/`finalize --push`; zostają tylko eksporty `reviewed-*`,
// (b) pliki `.hrcpsng` w korzeniu repo (np. `new_songs*.hrcpsng`) są
//     zaimportowane albo przerobione na zip,
// (c) minęło pół roku od wydania strony zapisującej zip (stare pliki
//     użytkowników).
//
// Usunąć razem z tym plikiem:
// - `HrcpsngFile.decode` — gałąź z [isLegacyHrcpsngJson];
// - `test/song_book/legacy_hrcpsng_json_test.dart`; przypadki starego JSON-a
//   w `published_songs_import_test.dart`;
// - piosenkomat: `upgradeLegacyHrcpsng` (`lib/hrcpsng.dart`),
//   `RunDir.upgradeLegacyFiles` i jego wywołanie w `pushedRun`, helper testów
//   `legacyHrcpsngJson` i przypadki, które go wołają (`hrcpsng_test`,
//   `run_test`), akapit o plikach sprzed zipa w `README.md`;
// - apka: przypadek starego JSON-a w `test/own_songs_test.dart`;
// - strona: przypadki starego JSON-a w `test/songs_file_duplicates_test.dart`.
//
// Osobne legacy z własnymi warunkami, niezwiązane z tym plikiem: migracja
// `own_sngs.hrcpsng` → baza w apce i JSON-owe załączniki starych apek
// w mejlach (`parse_contrib_email.dart`, w testach piosenkomatu
// `oldAppSongAttachment`).
//
// Bez Fluttera i bez `dart:io`.

import 'dart:convert';

import 'hrcpsng_file.dart';
import 'song_pool.dart';

/// Sekcja z oficjalnymi piosenkami.
const String _officialSection = 'official';

/// Sekcja z ukrytymi piosenkami — nazwa „conf” to format pliku.
const String _hiddenSection = 'conf';

/// Czy [bytes] to stary JSON: pierwszy znak poza BOM-em i białymi to `{`.
/// Zip zaczyna się od `PK`, także pusty.
bool isLegacyHrcpsngJson(List<int> bytes){
  int i = 0;
  if(bytes.length >= 3 && bytes[0] == 0xEF && bytes[1] == 0xBB && bytes[2] == 0xBF) i = 3;
  while(i < bytes.length && _JsonScanner._isWs(bytes[i])) i++;
  return i < bytes.length && bytes[i] == _JsonScanner._openObject;
}

/// Wpisy obu sekcji starego pliku w kolejności z pliku — resztę (odczyt
/// piosenek, kolejność, duplikaty) robi [HrcpsngFile.decode], jak dla zipa.
/// Wpisy czyta **z powtórzeniami** — zwykły `jsonDecode` zostawia
/// z powtórzonego klucza tylko ostatni. Pod `song` to, co tam leży (`null`,
/// gdy wpis nie jest mapą).
///
/// O puli mówi przedrostek id (`o!_`, `oc!_`), nie sekcja: id to tożsamość
/// piosenki (ulubione, albumy, oceny), więc zostaje, jakie jest. Sekcja dokłada
/// przedrostek tylko do id, które nie ma żadnego — nigdy drugiego obok
/// pierwszego (`o!_oc!_…`).
///
/// Rzuca [HrcpsngImportError].
List<HrcpsngMapSong> legacyHrcpsngSongMaps(List<int> bytes){
  try {
    return _entriesOf(bytes);
  } catch(e){
    throw HrcpsngImportError('legacyHrcpsngSongMaps', 'stary plik JSON jest uszkodzony ($e)');
  }
}

List<HrcpsngMapSong> _entriesOf(List<int> bytes){
  String content = utf8.decode(bytes);
  if(content.startsWith('\uFEFF')) content = content.substring(1);
  if(jsonDecode(content) is! Map) throw const FormatException('_entriesOf: plik nie jest obiektem JSON');
  final List<(String, String)> top = _JsonScanner(content).members();
  return [
    for(final (section, pool) in const [(_officialSection, SongPool.official), (_hiddenSection, SongPool.hidden)])
      // Ostatnie wystąpienie sekcji wygrywa, jak w `jsonDecode`.
      if(top.lastWhere((m) => m.$1 == section, orElse: () => (section, 'null')).$2 case final raw
          when raw.trimLeft().startsWith('{'))
        for(final (key, value) in _JsonScanner(raw).members())
          _entryOf(_idOf(key, pool), value),
  ];
}

HrcpsngMapSong _entryOf(String id, String json) => (id: id, source: id, song: switch(jsonDecode(json)){
  final Map entry => entry['song'],
  _ => null,
});

String _idOf(String key, SongPool section) =>
    SongPool.ofId(key).isOwn? section.idPrefix + key: key;

/// Przechodzi po poprawnym JSON-ie i wypisuje pola obiektu **z powtórzeniami**
/// — tego `jsonDecode` nie umie. Poprawność sprawdza wcześniej `jsonDecode`.
class _JsonScanner{

  static const int _quote = 0x22, _backslash = 0x5C, _colon = 0x3A, _comma = 0x2C;
  static const int _openObject = 0x7B, _closeObject = 0x7D, _openArray = 0x5B, _closeArray = 0x5D;

  final String s;
  int i = 0;

  _JsonScanner(this.s);

  int get _c => s.codeUnitAt(i);

  static bool _isWs(int c) => c == 0x20 || c == 0x09 || c == 0x0A || c == 0x0D;

  void _ws(){
    while(i < s.length && _isWs(_c)) i++;
  }

  /// Za cudzysłów zamykający; [decode] — z wartością napisu.
  String? _string({bool decode = false}){
    final start = i++;
    while(_c != _quote){
      if(_c == _backslash) i++;
      i++;
    }
    i++;
    return decode? jsonDecode(s.substring(start, i)) as String: null;
  }

  void _value(){
    _ws();
    final c = _c;
    if(c == _quote){
      _string();
      return;
    }
    if(c == _openObject || c == _openArray){
      final close = c == _openObject? _closeObject: _closeArray;
      i++;
      _ws();
      if(_c == close){
        i++;
        return;
      }
      while(true){
        if(c == _openObject){
          _ws();
          _string();
          _ws();
          i++; // ':'
        }
        _value();
        _ws();
        if(s.codeUnitAt(i++) == _comma) continue;
        return;
      }
    }
    // Liczba, true, false, null.
    while(i < s.length && !_isWs(_c) && _c != _comma && _c != _closeObject && _c != _closeArray) i++;
  }

  /// Pola obiektu, od którego zaczyna się tekst: (klucz, surowa wartość).
  List<(String, String)> members(){
    _ws();
    i++; // '{'
    final out = <(String, String)>[];
    _ws();
    if(_c == _closeObject) return out;
    while(true){
      _ws();
      final key = _string(decode: true)!;
      _ws();
      assert(_c == _colon);
      i++;
      _ws();
      final start = i;
      _value();
      out.add((key, s.substring(start, i)));
      _ws();
      if(s.codeUnitAt(i++) == _comma) continue;
      return out;
    }
  }

}

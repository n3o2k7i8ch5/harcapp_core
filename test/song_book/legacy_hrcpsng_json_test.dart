import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/song_book/hrcpsng_file.dart';
import 'package:harcapp_core/song_book/legacy_hrcpsng_json.dart';
import 'package:harcapp_core/song_book/song_editor/song_draft.dart';

Map _song(String title) =>
    (SongDraft.empty(id: 'x')..title = title).toMap();

/// Plik z dopisanym ręcznie drugim wpisem pod tym samym kluczem — mapa tego
/// nie wyrazi, JSON owszem.
String _withDuplicate() =>
    '{"official":{'
    '"o!_barka":{"song":${jsonEncode(_song('Barka'))},"index":0},'
    '"o!_ognisko":{"song":${jsonEncode(_song('Ognisko'))},"index":1},'
    '"o!_barka":{"song":${jsonEncode(_song('Barka wklejona'))},"index":0}'
    '},"conf":{}}';

List<int> _bytes(String s) => utf8.encode(s);

void main() {
  test('jsonDecode po cichu gubi zdublowany klucz — stąd własny odczyt', () {
    expect((jsonDecode(_withDuplicate())['official'] as Map), hasLength(2));
  });

  test('duplikaty wczytują się jako osobne piosenki, po tytule, i są zgłoszone', () {
    final songs = HrcpsngFile.decodeDrafts(_bytes(_withDuplicate()));
    expect([for (final s in songs.official) s.title], ['Barka', 'Barka wklejona', 'Ognisko']);
    expect([for (final s in songs.official) s.id], ['o!_barka', 'o!_barka', 'o!_ognisko']);
    expect(songs.hidden, isEmpty);
    expect(songs.duplicateIds, ['o!_barka']);
  });

  test('przedrostki id nigdy się nie sklejają: sekcja dokłada je tylko do gołego id', () {
    final content = jsonEncode({
      'official': {
        'oc!_barka': {'song': _song('Barka'), 'index': 0},
        'ognisko': {'song': _song('Ognisko'), 'index': 1},
      },
      'conf': {
        'o!_kotek': {'song': _song('Kotek'), 'index': 0},
        'tajna': {'song': _song('Tajna'), 'index': 1},
      },
    });
    final drafts = HrcpsngFile.decodeDrafts(_bytes(content));
    expect([for (final s in drafts.official) s.id], ['o!_kotek', 'o!_ognisko'],
        reason: 'o liście mówi przedrostek id, nie sekcja');
    expect([for (final s in drafts.hidden) s.id], ['oc!_barka', 'oc!_tajna']);

    // Piosenki zamiast szkiców — te same id i ta sama treść.
    final songs = HrcpsngFile.decodeSongs(_bytes(content));
    expect([for (final s in songs.official) s.id], ['o!_kotek', 'o!_ognisko']);
    expect([for (final s in songs.hidden) s.id], ['oc!_barka', 'oc!_tajna']);
    expect(
      [for (final s in songs.all) jsonEncode(s.toMap())],
      [for (final s in drafts.all) s.songJson],
    );
  });

  test('decodeLegacyHrcpsng: to samo, co HrcpsngFile.decode na starym pliku', () {
    final songs = decodeLegacyHrcpsng(_bytes(_withDuplicate()), (id, map) => '$id ${map['title']}');
    expect(songs.official, ['o!_barka Barka', 'o!_barka Barka wklejona', 'o!_ognisko Ognisko']);
    expect(songs.duplicateIds, ['o!_barka']);
  });

  test('rozpoznanie: pierwszy znak poza BOM-em i białymi to „{”', () {
    expect(isLegacyHrcpsngJson(_bytes(' \n\t{"official":{}}')), isTrue);
    expect(isLegacyHrcpsngJson([0xEF, 0xBB, 0xBF, ..._bytes('{}')]), isTrue);
    expect(isLegacyHrcpsngJson(_bytes('PK')), isFalse);
    expect(isLegacyHrcpsngJson(const []), isFalse);
    expect(HrcpsngFile.decodeDrafts([0xEF, 0xBB, 0xBF, ..._bytes(_withDuplicate())]).official, hasLength(3),
        reason: 'BOM z Notatnika nie psuje odczytu');
  });

  test('wpis, który nie jest piosenką → błąd z id', () {
    expect(
      () => HrcpsngFile.decodeDrafts(_bytes('{"official":{"o!_x":{"song":5,"index":0}},"conf":{}}')),
      throwsA(isA<HrcpsngImportError>().having((e) => e.message, 'message', contains('o!_x'))),
    );
  });

  test('zepsuty JSON → błąd odczytu, jak dotąd', () {
    expect(
      () => HrcpsngFile.decodeDrafts(_bytes('{"official": {')),
      throwsA(isA<HrcpsngImportError>().having((e) => e.message, 'message', contains('JSON'))),
    );
  });
}

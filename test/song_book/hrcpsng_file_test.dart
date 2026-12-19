import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/song_book/hrcpsng_file.dart';
import 'package:harcapp_core/song_book/piosenkomat/piosenkomat_data.dart';
import 'package:harcapp_core/song_book/song_editor/song_draft.dart';
import 'package:harcapp_core/song_book/song_yaml.dart';

Map<String, Object?> _song(String title) =>
    (SongDraft.empty(id: 'x')..title = title).toMap();

/// Ścieżki wpisów zipa, w kolejności z pliku.
List<String> _paths(List<int> zip) => [for (final f in ZipDecoder().decodeBytes(zip).files) f.name];

/// Zip z gotowych wpisów (ścieżka, treść) — taki, jaki zrobi człowiek albo
/// inny program.
List<int> _zip(List<(String, String)> files) {
  final archive = Archive();
  for (final (path, text) in files) {
    archive.add(ArchiveFile.bytes(path, utf8.encode(text)));
  }
  return ZipEncoder().encodeBytes(archive);
}

void main() {
  test('zapis i odczyt: foldery z przedrostka id, kolejność z tytułu', () {
    final zip = HrcpsngFile.encode([
      ('o!_ognisko', _song('Ognisko')),
      ('oc!_tajna', _song('Tajna')),
      ('o!_barka', _song('Barka')),
    ]);
    expect(_paths(zip), ['hidden/oc!_tajna.yaml', 'official/o!_barka.yaml', 'official/o!_ognisko.yaml']);

    final songs = HrcpsngFile.decodeSongs(zip);
    expect([for (final s in songs.official) s.id], ['o!_barka', 'o!_ognisko']);
    expect([for (final s in songs.hidden) s.id], ['oc!_tajna']);
    expect(songs.duplicateIds, isEmpty);
    expect(jsonEncode(songs.official.first.toMap()), jsonEncode(_song('Barka')));
  });

  test('wpis to YAML śpiewnika', () {
    final zip = HrcpsngFile.encode([('o!_barka', _song('Barka'))]);
    final file = ZipDecoder().decodeBytes(zip).files.single;
    expect(utf8.decode(file.content), songToYaml('o!_barka', _song('Barka')));
  });

  test('deterministyczny: stała data wpisów, ten sam zestaw → te same bajty w każdej kolejności', () {
    final List<(String, Map<String, Object?>)> songs = [
      ('o!_a', _song('A')),
      ('o!_b', _song('B')),
      ('oc!_c', _song('C')),
    ];
    final List<int> first = HrcpsngFile.encode(songs);
    expect(HrcpsngFile.encode(songs.reversed), first);
    // Stała data wpisów w nagłówku ZIP (1980-01-01 00:00:00 w formacie DOS) —
    // niezależna od zegara systemowego.
    const int dos1980Jan1 = (1 << 21) | (1 << 16);
    for (final ArchiveFile file in ZipDecoder().decodeBytes(first).files) {
      expect(file.lastModTime, dos1980Jan1, reason: file.name);
    }
  });

  test('pusty warsztat: pusty zip, który się wczytuje', () {
    final zip = HrcpsngFile.encode(const []);
    final songs = HrcpsngFile.decodeDrafts(zip);
    expect(songs.all, isEmpty);
    expect(songs.duplicateIds, isEmpty);
  });

  test('zapis: zdublowane id i id bez przedrostka → błąd', () {
    expect(
      () => HrcpsngFile.encode([('o!_barka', _song('Barka')), ('o!_barka', _song('Barka 2'))]),
      throwsA(isA<HrcpsngDuplicateIdError>().having((e) => e.ids, 'ids', ['o!_barka'])),
    );
    expect(
      () => HrcpsngFile.encode([('moja', _song('Moja'))]),
      throwsA(isA<HrcpsngUnprefixedIdError>().having((e) => e.ids, 'ids', ['moja'])),
    );
  });

  test('kolizje nazw plików: unikalne sufiksy, odczyt wszystkich wpisów', () {
    final zip = HrcpsngFile.encode([
      ('o!_x~2', _song('X tylda')),
      ('o!_x_2', _song('X podkreślnik')),
      ('o!_X_2', _song('X wielka')),
    ]);
    expect(_paths(zip), ['official/o!_X_2.yaml', 'official/o!_x_2_2.yaml', 'official/o!_x_2_3.yaml']);
    expect(HrcpsngFile.decodeDrafts(zip).official.map((s) => s.id).toSet(), {'o!_x~2', 'o!_x_2', 'o!_X_2'});
  });

  test('odczyt: zdublowane id (dwa pliki z tym samym id) wczytuje i zgłasza', () {
    final zip = _zip([
      ('official/o!_barka.yaml', songToYaml('o!_barka', _song('Barka'))),
      ('official/barka_kopia.yaml', songToYaml('o!_barka', _song('Barka kopia'))),
    ]);
    final songs = HrcpsngFile.decodeDrafts(zip);
    expect([for (final s in songs.official) s.title], ['Barka', 'Barka kopia']);
    expect(songs.duplicateIds, ['o!_barka']);
  });

  test('odczyt: id z treści, nie z nazwy pliku; obce i ukryte pliki pominięte; folder-opakowanie', () {
    final zip = _zip([
      ('piosenki/official/zmieniona_nazwa.yaml', songToYaml('o!_barka', _song('Barka'))),
      ('piosenki/hidden/oc!_tajna.yaml', songToYaml('oc!_tajna', _song('Tajna'))),
      ('__MACOSX/piosenki/official/._zmieniona_nazwa.yaml', 'śmieci'),
      ('piosenki/official/._oc!_tajna.yaml', 'śmieci'),
      ('piosenki/official/.gitkeep', ''),
      ('piosenki/official/.o!_barka.yaml.swp', 'śmieci'),
      ('piosenki/hidden/.~lock.notatki#', 'śmieci'),
      ('piosenki/.DS_Store', 'śmieci'),
      ('README.txt', 'śmieci'),
      ('./piosenki/official/./o!_ognisko.yaml', songToYaml('o!_ognisko', _song('Ognisko'))),
    ]);
    final songs = HrcpsngFile.decodeDrafts(zip);
    expect([for (final s in songs.official) s.id], ['o!_barka', 'o!_ognisko']);
    expect([for (final s in songs.hidden) s.id], ['oc!_tajna']);
  });

  test('odczyt: plik w folderze puli nie na swoim miejscu → błąd ze ścieżką, nie cicha strata', () {
    final yaml = songToYaml('o!_barka', _song('Barka'));
    for (final (path, problem) in [
      ('official/o!_barka.yml', '.yaml'),
      ('official/notatka.txt', '.yaml'),
      ('Official/o!_barka.yaml', 'ma się nazywać'),
      ('official/stare/o!_barka.yaml', 'podfolderów'),
      ('songs/new_songs/official/o!_barka.yaml', 'najwyżej w jednym folderze'),
    ]) {
      expect(
        () => HrcpsngFile.decodeDrafts(_zip([('hidden/oc!_tajna.yaml', songToYaml('oc!_tajna', _song('Tajna'))), (path, yaml)])),
        throwsA(isA<HrcpsngImportError>().having((e) => e.message, 'message', allOf(contains(path), contains(problem)))),
        reason: path,
      );
    }
  });

  test('odczyt: pliki są, piosenek nie ma → błąd; same śmieci systemowe — pusty plik', () {
    expect(
      () => HrcpsngFile.decodeDrafts(_zip([('piosenki/barka.yaml', songToYaml('o!_barka', _song('Barka')))])),
      throwsA(isA<HrcpsngImportError>().having((e) => e.message, 'message', contains('nie ma tu folderów'))),
    );
    expect(HrcpsngFile.decodeDrafts(_zip([('__MACOSX/._x', 'śmieci'), ('.DS_Store', 'śmieci')])).all, isEmpty);
  });

  test('odczyt: ucięty zip, śmieci za „PK”, uszkodzony wpis → HrcpsngImportError', () {
    final zip = HrcpsngFile.encode([('o!_barka', _song('Barka')), ('oc!_tajna', _song('Tajna'))]);
    expect(() => HrcpsngFile.decodeDrafts(zip.sublist(0, zip.length ~/ 2)), throwsA(isA<HrcpsngImportError>()),
        reason: 'bez spisu plików na końcu dekoder oddałby puste archiwum');
    expect(() => HrcpsngFile.decodeDrafts(zip.sublist(0, zip.length - 1)), throwsA(isA<HrcpsngImportError>()));
    expect(() => HrcpsngFile.decodeDrafts([0x50, 0x4B, 3, 4, 1, 2, 3]), throwsA(isA<HrcpsngImportError>()));

    // Bajty skompresowanej treści pierwszego wpisu (za nagłówkiem i nazwą).
    final corrupted = [...zip];
    final dataStart = 30 + (zip[26] | zip[27] << 8) + (zip[28] | zip[29] << 8);
    for (var i = dataStart; i < dataStart + 8; i++) {
      corrupted[i] ^= 0xFF;
    }
    expect(() => HrcpsngFile.decodeDrafts(corrupted),
        throwsA(isA<HrcpsngImportError>().having((e) => e.message, 'message', contains('hidden/oc!_tajna.yaml'))));
  });

  test('odczyt: id niepasujące do folderu albo bez przedrostka → błąd ze ścieżką', () {
    for (final (path, id) in [
      ('official/oc!_tajna.yaml', 'oc!_tajna'),
      ('hidden/o!_barka.yaml', 'o!_barka'),
      ('official/moja.yaml', 'moja'),
    ]) {
      expect(
        () => HrcpsngFile.decodeDrafts(_zip([(path, songToYaml(id, _song('X')))])),
        throwsA(isA<HrcpsngImportError>().having((e) => e.message, 'message', allOf(contains(path), contains('nie pasuje do folderu')))),
        reason: path,
      );
    }
  });

  test('odczyt: zły YAML, zła piosenka, nie zip → HrcpsngImportError', () {
    expect(() => HrcpsngFile.decodeDrafts(_zip([('official/x.yaml', 'title: [')])),
        throwsA(isA<HrcpsngImportError>().having((e) => e.message, 'message', contains('official/x.yaml'))));
    expect(() => HrcpsngFile.decodeDrafts(_zip([('official/x.yaml', 'id: o!_x\ntitle: X\nformat:\n  name: column\n  version: 1\nparts: 5\n')])),
        throwsA(isA<HrcpsngImportError>().having((e) => e.message, 'message',
            allOf(contains('official/x.yaml'), contains('„parts”'), contains("type 'int'")))),
        reason: 'komunikat mówi, które pole i co z nim nie tak');
    expect(() => HrcpsngFile.decodeDrafts(utf8.encode('to nie zip')), throwsA(isA<HrcpsngImportError>()));
    expect(() => HrcpsngFile.decodeDrafts(const []), throwsA(isA<HrcpsngImportError>()));
  });

  test('odczyt: YAML bez pola format albo z pustym → HrcpsngImportError ze ścieżką', () {
    for (final String yaml in ['id: o!_x\ntitle: X\n', 'id: o!_x\ntitle: X\nformat:\n']) {
      expect(() => HrcpsngFile.decodeSongs(_zip([('official/x.yaml', yaml)])),
          throwsA(isA<HrcpsngImportError>().having((e) => e.message, 'message', allOf(contains('official/x.yaml'), contains('format')))),
          reason: yaml);
    }
  });

  test('błąd odczytu: opis dla człowieka osobno, klasa i funkcja w toString', () {
    try {
      HrcpsngFile.decodeDrafts(utf8.encode('to nie zip'));
      fail('HrcpsngImportError expected');
    } on HrcpsngImportError catch (e) {
      expect(e.message, 'to nie zip z piosenkami ani stary plik JSON');
      expect('$e', 'HrcpsngImportError: HrcpsngFile.decode: ${e.message}');
    }
  });

  test('szkice: ślad piosenkomatu jedzie i wraca', () {
    final draft = SongDraft.empty(id: 'o!_szkic')
      ..title = 'Szkic'
      ..piosenkomatData = const PiosenkomatData(threadId: 't1', kind: SubmissionKind.correction, rejected: true);
    final zip = HrcpsngFile.encode([(draft.id, draft.toMap(withPiosenkomatData: true))]);
    final back = HrcpsngFile.decodeDrafts(zip).official.single;
    expect(back.piosenkomatData!.threadId, 't1');
    expect(back.piosenkomatData!.rejected, isTrue);
  });

  test('ślad w innej wersji: komunikat piosenkomatu, nie ogólny błąd', () {
    final map = (SongDraft.empty(id: 'o!_szkic')
          ..title = 'Szkic'
          ..piosenkomatData = const PiosenkomatData(threadId: 't1'))
        .toMap(withPiosenkomatData: true);
    (map['piosenkomat'] as Map).remove(PiosenkomatData.PARAM_FORMAT);
    expect(
      () => HrcpsngFile.decodeDrafts(HrcpsngFile.encode([('o!_szkic', map)])),
      throwsA(isA<HrcpsngImportError>().having((e) => e.message, 'message', contains('sprzed wersjonowania'))),
    );
  });

  test('nazwa pliku piosenek: tylko .hrcpsng', () {
    expect(isSongFileName('reviewed-new.hrcpsng'), isTrue);
    expect(isSongFileName('3_songs.HRCPSNG'), isTrue);
    expect(isSongFileName('3_songs.hrcpsng.zip'), isFalse);
    expect(isSongFileName('piosenki.zip'), isFalse);
    expect(isSongFileName('zgloszenie.hrcpsngsbm'), isFalse);
  });
}

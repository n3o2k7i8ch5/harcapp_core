import 'dart:io';

import 'package:harcapp_core/song_book/hrcpsng_file.dart';
import 'package:harcapp_core/song_book/legacy_hrcpsng_json.dart';
import 'package:harcapp_core/song_book/piosenkomat/piosenkomat_data.dart';
import 'package:harcapp_core/song_book/piosenkomat/song_issue.dart';
import 'package:harcapp_core/song_book/song_map_keys.dart';
import 'package:path/path.dart' as p;
import 'package:piosenkomat/run_dir.dart';
import 'package:piosenkomat/classify.dart';
import 'package:piosenkomat/hrcpsng.dart';
import 'package:piosenkomat/similarity.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  test('plik .hrcpsng wczytuje się z powrotem ze zgodą', () async {
    final c = classify(msgFrom(await completeEmail()), book: SongbookIndex.empty);
    final song = c.song!;

    final decoded = HrcpsngFile.decodeDrafts(encodeHrcpsng([song])).official;
    expect(decoded, hasLength(1));
    expect(decoded.single.contributorData!.acceptedRulesVersion, 'v05.10.2025');
    expect(decoded.single.youtubeVideoId, 'dQw4w9WgXcQ');
    expect(decoded.single.hasChords, isTrue);
  });

  test('pliku ze zdublowanym id nie zapisujemy — ani nie zmieniamy id po cichu', () async {
    final a = classify(msgFrom(await completeEmail()), book: SongbookIndex.empty).song!;
    final b = classify(msgFrom(await completeEmail()), book: SongbookIndex.empty).song!;
    expect(a.id, b.id);
    expect(() => encodeHrcpsng([a, b]),
        throwsA(isA<HrcpsngDuplicateIdError>().having((e) => e.ids, 'ids', [a.id])));
  });

  test('assignUniqueIds: sufiks w piosence, nie tylko w pliku', () async {
    final a = classify(msgFrom(await completeEmail()), book: SongbookIndex.empty).song!;
    final b = classify(msgFrom(await completeEmail()), book: SongbookIndex.empty).song!;
    assignUniqueIds([a, b]);
    expect(b.id, '${a.id}~2');
    expect(HrcpsngFile.decodeDrafts(encodeHrcpsng([a, b])).official.map((s) => s.id).toSet(), {a.id, b.id});
  });

  test('ślad piosenkomatu jedzie do pliku tylko na życzenie i wraca w całości', () async {
    final c = classifyBatch([msgFrom(await completeEmail(song: sampleSong(yt: null), userMessage: 'hej'))],
        book: SongbookIndex.empty, run: 'run-x').single;
    final song = c.song!;
    expect(HrcpsngFile.decodeDrafts(encodeHrcpsng([song])).official.single.piosenkomatData, isNull,
        reason: 'domyślnie pole nie wychodzi — inaczej wyciekłoby do bazy piosenek');

    final back = HrcpsngFile.decodeDrafts(encodeHrcpsng([song], withPiosenkomatData: true)).official.single;
    final data = back.piosenkomatData!;
    expect(data.threadId, c.submission.threadId);
    expect(data.kind, SubmissionKind.newSong);
    expect(data.isOldApp, isFalse);
    expect(data.userMessage, 'hej');
    expect(data.run, 'run-x');
    expect(data.sentAt, c.submission.sentAt);
    expect(data.issues.map((i) => i.issue), [SongIssue.userMessage, SongIssue.missingYoutube]);
  });

  test('eksport ze strony w innej wersji → STOP, nie cichy przegląd bez werdyktów', () async {
    final c = classifyBatch([msgFrom(await completeEmail())], book: SongbookIndex.empty, run: 'run-x').single;
    // Dokładnie to, co oddaje starsza strona: ten sam plik bez wersji śladu —
    // jej „nie wchodzi” i odpowiedź do autora siedzą pod nazwami, których
    // ta wersja nie zna, więc przegląd przepadłby bez słowa.
    final map = c.song!.toMap(withPiosenkomatData: true);
    (map[SongKeys.PARAM_PIOSENKOMAT] as Map).remove(PiosenkomatData.PARAM_FORMAT);
    final path = p.join(tempDir().path, 'reviewed-new.hrcpsng');
    File(path).writeAsBytesSync(HrcpsngFile.encode([(c.song!.id, map)]));

    expect(
      () => readHrcpsng(path),
      throwsA(isA<FileSystemException>().having((e) => e.message, 'message',
          allOf(contains('sprzed wersjonowania'), contains('wyeksportuj piosenki ponownie')))),
    );
  });

  test('strip: zgadnięty cel poprawki jedzie z dopiskiem na liście „podmień”', () async {
    const lyrics = 'Płonie ognisko i szumią knieje\nDrużynowy jest wśród nas\n'
        'Opowiada starodawne dzieje\nBohaterski wskrzesza czas';
    final book = bookWith([sampleSong(title: 'Stara', lyrics: lyrics)]);
    // Bez deklaracji celu: narzędzie dobiera najbliższą i to oznacza.
    final c = classify(
        msgFrom(await completeEmail(
            isNew: false, song: sampleSong(title: 'Stara', lyrics: '$lyrics\nDopisana zwrotka na koniec'))),
        book: book);
    final song = c.song!;
    expect(song.piosenkomatData!.correctionTargetGuessed, isTrue);
    final replacements = stripPiosenkomat([song]).replacements;
    expect(replacements.single.id, 'tmp');
    expect(replacements.single.guessed, isTrue, reason: 'podmiana po złym id kosztuje cudzą piosenkę');
  });

  test('strip: kopie bez śladu, poprawka pod id poprawianej piosenki, oryginały nietknięte', () async {
    final book = bookWith([sampleSong(id: 'o!_stara', title: 'Stara', lyrics: 'Ala ma kota\nA kot ma Ale')]);
    final items = classifyBatch([
      msgFrom(await completeEmail(song: sampleSong(title: 'Nowa', lyrics: 'Zupelnie inne')), id: 'n'),
      msgFrom(await completeEmail(isNew: false, basedOnSongId: 'o!_stara', song: sampleSong(title: 'Stara (popr.)', lyrics: 'Ala ma kota\nA kot ma Ale\nZwrotka')), id: 'c'),
    ], book: book);
    final songs = [for (final c in items) c.song!];
    expect(songs[1].piosenkomatData!.correctionTarget, 'o!_stara');
    expect(songs.every((s) => s.piosenkomatData?.threadId != null), isTrue,
        reason: 'przed stripem id wątku wiąże piosenkę ze zgłoszeniem');
    // Poprawka zrobiona w apce na własnej kopii przyjeżdża z pamięcią
    // o pierwowzorze w samej piosence.
    songs[1].basedOnSongId = 'o!_stara';
    final (songs: stripped, :replacements) = stripPiosenkomat(songs);
    expect(stripped.every((s) => s.piosenkomatData == null), isTrue);
    expect(stripped.every((s) => s.basedOnSongId == null), isTrue,
        reason: 'do bazy jedzie sama piosenka, bez pamięci o poprawianiu');
    expect(stripped[1].id, 'o!_stara', reason: 'apka referencjonuje piosenki po id');
    expect(replacements.single.id, 'o!_stara');
    expect(replacements.single.title, 'Stara (popr.)');
    expect(replacements.single.guessed, isFalse, reason: 'cel podany przez apkę');
    expect(stripped[0].id, startsWith('o!_'));
    expect(stripped.every((s) => s.contributorData?.email.isNotEmpty ?? false), isTrue,
        reason: 'contributor_data zostaje — to dane autora, nie nasz ślad');
    expect(HrcpsngFile.decodeDrafts(encodeHrcpsng(stripped)).all.map((s) => s.toMap(withPiosenkomatData: true).toString()),
        everyElement(isNot(contains('thread_id'))), reason: 'id wątku ze skrzynki nie wycieka');
    // Przegląd zostaje ze śladem: osoby i `summary.md` czytają go także po
    // złożeniu `final-*`, w dowolnej kolejności.
    expect(songs.every((s) => s.piosenkomatData != null), isTrue);
    expect(songs[1].id, isNot('o!_stara'));
  });

  test('poprawka piosenki z conf: w pliku w folderze ukrytych, id bez sklejonych przedrostków', () async {
    const lyrics = 'Ala ma kota\nA kot ma Ale';
    final book = bookWith([sampleSong(id: 'oc!_stara', title: 'Stara', lyrics: lyrics)]);
    final c = classify(
        msgFrom(await completeEmail(
            isNew: false, basedOnSongId: 'oc!_stara', song: sampleSong(title: 'Stara', lyrics: '$lyrics\nZwrotka'))),
        book: book);
    final stripped = stripPiosenkomat([c.song!]).songs;
    expect(stripped.single.id, 'oc!_stara');

    final content = encodeHrcpsng(stripped);
    // Odczyt pilnuje, by folder zgadzał się z przedrostkiem id.
    final songs = HrcpsngFile.decodeDrafts(content);
    expect(songs.official, isEmpty);
    expect(songs.hidden.single.id, 'oc!_stara');
  });

  test('upgradeLegacyHrcpsng: stary JSON → zip w miejscu, te same piosenki ze śladem', () async {
    final c = classifyBatch([msgFrom(await completeEmail())], book: SongbookIndex.empty, run: 'run-x').single;
    final path = p.join(tempDir().path, 'candidates-new.hrcpsng');
    File(path).writeAsStringSync(legacyHrcpsngJson([c.song!], withPiosenkomatData: true));
    final before = readHrcpsng(path);

    expect(upgradeLegacyHrcpsng(path), isTrue);
    expect(isLegacyHrcpsngJson(File(path).readAsBytesSync()), isFalse);
    final after = readHrcpsng(path);
    expect([for (final s in after) s.toMap(withPiosenkomatData: true)],
        [for (final s in before) s.toMap(withPiosenkomatData: true)]);
    expect(after.single.piosenkomatData!.run, 'run-x');

    final zip = File(path).readAsBytesSync();
    expect(upgradeLegacyHrcpsng(path), isFalse, reason: 'zip zostaje, jaki był');
    expect(File(path).readAsBytesSync(), zip);
    expect(upgradeLegacyHrcpsng(p.join(tempDir().path, 'brak.hrcpsng')), isFalse);
  });

  test('nazwy plików przebiegu', () {
    final run = RunDir.current(root: 'x');
    final dir = run.path;
    expect(dir, p.join('x', 'out', 'run'), reason: 'przebieg jest jeden naraz — zawsze ten sam katalog');
    expect(run.candidates(SubmissionKind.newSong), p.join(dir, 'candidates-new.hrcpsng'));
    expect(run.candidates(SubmissionKind.correction), p.join(dir, 'candidates-correction.hrcpsng'));
    expect(run.reviewed(SubmissionKind.newSong), p.join(dir, 'reviewed-new.hrcpsng'));
    expect(run.finalSongs(SubmissionKind.correction), p.join(dir, 'final-correction.hrcpsng'));
    expect(run.plan, p.join(dir, 'plan.json'));
    expect(run.report, p.join(dir, 'report.txt'));
    expect(run.people, p.join(dir, 'people.dart'));
    expect(run.drafts, p.join(dir, 'drafts.json'));
    expect(run.summary, p.join(dir, 'summary.md'));
  });

  test('archiwum: katalog przebiegu obok out/, drugi raz z sufiksem', () {
    final root = tempDir().path;
    expect(archivePath('run-1', root: root), p.join(root, 'archive', 'run-1'));
    Directory(p.join(root, 'archive', 'run-1')).createSync(recursive: true);
    expect(archivePath('run-1', root: root), p.join(root, 'archive', 'run-1~2'));
  });
}

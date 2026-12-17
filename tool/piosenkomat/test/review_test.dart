
import 'package:harcapp_core/song_book/piosenkomat/piosenkomat_data.dart';
import 'package:harcapp_core/song_book/piosenkomat/song_issue.dart';
import 'package:harcapp_core/song_book/song_editor/song_draft.dart';
import 'package:piosenkomat/classify.dart';
import 'package:piosenkomat/hrcpsng.dart';
import 'package:piosenkomat/model.dart';
import 'package:piosenkomat/plan.dart';
import 'package:piosenkomat/review.dart';
import 'package:piosenkomat/similarity.dart';
import 'package:test/test.dart';

import 'helpers.dart';

const _new = SubmissionKind.newSong;
const _corr = SubmissionKind.correction;

/// Dwa zgłoszenia nowych piosenek, każde z innego wątku: stan po `scan`.
Future<(RunPlan, List<SongDraft>)> _run() async {
  final items = classifyBatch([
    msgFrom(await completeEmail(song: sampleSong(title: 'Pierwsza', lyrics: 'Ala ma kota\nA kot ma Ale')), id: 'm1'),
    msgFrom(await completeEmail(song: sampleSong(title: 'Druga', lyrics: 'Wlazl kotek na plotek\nI mruga')), id: 'm2'),
  ], book: SongbookIndex.empty, run: 'test');
  expect(items.every((c) => c.isClean), isTrue);
  final songs = [for (final c in items) c.song!];
  return (RunPlan.fromClassified(items, id: 'test'), songs);
}

/// Stan po `scan` widziany oczami `review`: co automat zaproponował
/// i piosenki, z których da się złożyć plik zwrotny.
Future<(List<ReviewCandidate>, List<SongDraft>)> _scanned() async {
  final (plan, songs) = await _run();
  return (collectCandidates(plan, roundTrip(songs), _new), songs);
}

void main() {
  _verdictTests();

  test('id wątku przeżywa zapis i odczyt pliku', () async {
    final (_, songs) = await _run();
    final back = roundTrip(songs);
    expect(back.map((s) => s.piosenkomatData?.threadId).toSet(), {'m1', 'm2'});
  });

  test('plan wiąże piosenkę z wątkiem', () async {
    final (plan, songs) = await _run();
    expect([for (final e in plan.threads.entries) if (e.value.song != null) e.key], ['m1', 'm2']);
    expect(plan.threads['m1']!.song!.title, 'Pierwsza');
    expect(plan.threads['m1']!.song!.songId, songs.first.id);
  });

  test('nic nie usunięte: wszystko wchodzi', () async {
    final (candidates, songs) = await _scanned();
    final result = reviewDiff(kind: _new, candidates: candidates, reviewed: roundTrip(songs));
    expect(result.accepted.length, 2);
    expect(result.removed, isEmpty);
    expect(result.mustStop, isFalse);
  });

  test('usunięta na stronie → odrzucona; uwagi w piosence bez znaczenia', () async {
    final (candidates, songs) = await _scanned();
    final kept = roundTrip([songs.first]);
    // Zostawiona pastylka nic nie zmienia: piosenka jest → wchodzi.
    kept.single.piosenkomatData = const PiosenkomatData(
        threadId: 'm1', issues: [PiosenkomatIssue(SongIssue.missingYoutube)]);
    final result = reviewDiff(kind: _new, candidates: candidates, reviewed: kept);
    expect(result.acceptedThreads, ['m1']);
    expect(result.removed.single.title, 'Druga');
    expect(result.rejectedThreads, ['m2']);
  });

  test('tytuł poprawiony przy przeglądzie nie robi z piosenki odrzuconej', () async {
    final (candidates, songs) = await _scanned();
    final edited = roundTrip(songs);
    edited.first.title = 'Pierwsza (poprawiony tytuł)';
    final result = reviewDiff(kind: _new, candidates: candidates, reviewed: edited);
    expect(result.removed, isEmpty);
    expect(result.accepted.map((m) => m.matchedBy), everyElement(MatchedBy.threadId));
  });

  test('strona zgubiła pole piosenkomat → dopasowanie po id piosenki', () async {
    final (candidates, songs) = await _scanned();
    final stripped = roundTrip(songs);
    for (final s in stripped) {
      s.piosenkomatData = null;
    }
    final first = stripped.firstWhere((s) => s.title == 'Pierwsza');
    final result = reviewDiff(kind: _new, candidates: candidates, reviewed: [first]);
    expect(result.accepted.single.matchedBy, MatchedBy.songId);
    expect(result.rejectedThreads, ['m2']);
  });

  test('bez id wątku → id piosenki dokładnie, `~2` to inna piosenka', () {
    // Dwie „Barki” SDM w paczce: druga dostała sufiks przy scan.
    ReviewCandidate candidate(String thread, String id) =>
        ReviewCandidate(threadId: thread, planned: PlannedSong(songId: id, title: 'Barka'));
    final candidates = [candidate('a', 'o!_barka@sdm'), candidate('b', 'o!_barka@sdm~2')];
    final second = SongDraft.empty(id: 'o!_barka@sdm~2')..title = 'Barka';
    final result = reviewDiff(kind: _new, candidates: candidates, reviewed: [second]);
    expect(result.accepted.single.candidate.threadId, 'b', reason: 'nie pierwsza „Barka”');
    expect(result.accepted.single.matchedBy, MatchedBy.songId);
    expect(result.rejectedThreads, ['a']);
  });

  test('piosenka spoza kandydatów → STOP, nie „pomijam”', () async {
    final (candidates, songs) = await _scanned();
    final obca = sampleSong(title: 'Dorzucona recznie', lyrics: 'Zupelnie inne slowa tutaj');
    obca.id = 'o!_dorzucona_recznie';
    final result = reviewDiff(
        kind: _new, candidates: candidates, reviewed: roundTrip([...songs, obca]));
    expect(result.foreign.map((s) => s.title), ['Dorzucona recznie']);
    expect(result.mustStop, isTrue);
  });

  test('obcy wątek → STOP, choćby tytuł pasował do kandydata', () async {
    final (candidates, songs) = await _scanned();
    final back = roundTrip(songs);
    // „Pierwsza” z innego przebiegu: ten sam tytuł i tekst, inny wątek.
    final obca = back.firstWhere((s) => s.title == 'Pierwsza')
      ..piosenkomatData = const PiosenkomatData(kind: _new, threadId: 'z-innego-przebiegu');
    final druga = back.firstWhere((s) => s.title == 'Druga');
    final result = reviewDiff(kind: _new, candidates: candidates, reviewed: [obca, druga]);
    expect(result.foreign.map((s) => s.title), ['Pierwsza']);
    expect(result.mustStop, isTrue);
    expect(result.removed.map((c) => c.threadId), ['m1']);
  });

  test('poprawka w pliku nowych → STOP (zły plik)', () async {
    final (candidates, songs) = await _scanned();
    final back = roundTrip(songs);
    back.first.piosenkomatData = const PiosenkomatData(kind: _corr, threadId: 'm1');
    final result = reviewDiff(kind: _new, candidates: candidates, reviewed: back);
    expect(result.wrongKind, hasLength(1));
    expect(result.mustStop, isTrue);
  });

  test('dwie zachowane poprawki tej samej piosenki → STOP', () async {
    final book = bookWith([sampleSong(lyrics: 'Ala ma kota\nA kot ma Ale')]);
    final items = classifyBatch([
      msgFrom(await completeEmail(isNew: false, basedOnSongId: 'tmp', song: sampleSong(lyrics: 'Ala ma kota\nA kot ma Ale\nX')), id: 'a'),
      msgFrom(await completeEmail(isNew: false, basedOnSongId: 'tmp', song: sampleSong(lyrics: 'Ala ma kota\nA kot ma Ale\nY')), id: 'b'),
    ], book: book);
    expect(items.map((c) => c.destination), everyElement(Destination.candidate));
    final songs = [for (final c in items) c.song!];
    assignUniqueIds(songs);
    final plan = RunPlan.fromClassified(items, id: 'test');
    final candidates = collectCandidates(plan, roundTrip(songs), _corr);
    final result = reviewDiff(kind: _corr, candidates: candidates, reviewed: roundTrip(songs));
    expect(result.duplicateTargets.keys, ['tmp']);
    expect(result.mustStop, isTrue);
    // Zostawiona jedna → OK.
    final one = reviewDiff(kind: _corr, candidates: candidates, reviewed: roundTrip([songs.first]));
    expect(one.mustStop, isFalse);
    expect(one.acceptedThreads, ['a']);
    expect(one.rejectedThreads, ['b']);
  });

  test('collectCandidates filtruje po rodzaju', () async {
    final items = classifyBatch([
      msgFrom(await completeEmail(song: sampleSong(title: 'Nowa', lyrics: 'Ala ma kota')), id: 'n'),
      msgFrom(await completeEmail(isNew: false, song: sampleSong(title: 'Popr', lyrics: 'Wlazl kotek')), id: 'c'),
    ], book: SongbookIndex.empty);
    final plan = RunPlan.fromClassified(items, id: 'test');
    final songs = [for (final c in items) c.song!];
    expect(collectCandidates(plan, songs, _new).map((p) => p.threadId), ['n']);
    expect(collectCandidates(plan, songs, _corr).map((p) => p.threadId), ['c']);
  });
}

void _verdictTests() {
  test('przełącznik „nie wchodzi”: piosenka wraca w pliku, ale odpada', () async {
    final (candidates, songs) = await _scanned();
    final back = roundTrip(songs);
    // „Druga” zgaszona — zostaje w pliku, ale do śpiewnika nie wchodzi.
    // Po odczycie kolejność jest inna niż przy zapisie, więc szukamy po tytule.
    final second = back.firstWhere((s) => s.title == 'Druga');
    second.piosenkomatData = second.piosenkomatData!.copyWith(rejected: true);

    final r = reviewDiff(kind: _new, candidates: candidates, reviewed: back);
    expect(r.accepted.map((m) => m.reviewed.title), ['Pierwsza']);
    expect(r.turnedDown.map((m) => m.reviewed.title), ['Druga']);
    expect(r.removed, isEmpty, reason: 'nie skasowana, tylko zgaszona');
    expect(r.rejectedThreads, ['m2'], reason: 'dla etykiet to jedno i to samo');
    expect(r.mustStop, isFalse);
  });

  test('bez zgaszonego przełącznika piosenka wchodzi', () async {
    final (plan, songs) = await _run();
    final back = roundTrip(songs);
    expect(back.every((s) => !s.piosenkomatData!.rejected), isTrue);
    final r = reviewDiff(
        kind: _new, candidates: collectCandidates(plan, back, _new), reviewed: back);
    expect(r.accepted.length, 2);
    expect(r.turnedDown, isEmpty);
  });

  test('odpowiedź do autora jedzie niezależnie od werdyktu', () async {
    final (candidates, songs) = await _scanned();
    final back = roundTrip(songs);
    final first = back.firstWhere((s) => s.title == 'Pierwsza');
    final second = back.firstWhere((s) => s.title == 'Druga');
    first.piosenkomatData = first.piosenkomatData!
        .copyWith(reviewNote: () => 'Dodałem, popraw literówkę.');
    second.piosenkomatData = second.piosenkomatData!.copyWith(
        rejected: true, reviewNote: () => 'Brakuje chwytów.');

    final r = reviewDiff(kind: _new, candidates: candidates, reviewed: back);
    expect(r.reviewNotes, {
      'm1': 'Dodałem, popraw literówkę.',
      'm2': 'Brakuje chwytów.',
    });
    expect(r.accepted.single.reviewed.title, 'Pierwsza',
        reason: 'uwaga nie wyrzuca ze śpiewnika — od tego jest przełącznik');
  });

  test('odpowiedź przeżywa zapis i odczyt pliku', () async {
    final (_, songs) = await _run();
    final pierwsza = songs.firstWhere((s) => s.title == 'Pierwsza');
    pierwsza.piosenkomatData = pierwsza.piosenkomatData!
        .copyWith(rejected: true, reviewNote: () => 'Dorzuć chwyty.');
    final back = roundTrip(songs);
    final first = back.firstWhere((s) => s.title == 'Pierwsza');
    expect(first.piosenkomatData!.rejected, isTrue);
    expect(first.piosenkomatData!.reviewNote, 'Dorzuć chwyty.');
    expect(back.firstWhere((s) => s.title == 'Druga').piosenkomatData!.rejected, isFalse);
  });
}

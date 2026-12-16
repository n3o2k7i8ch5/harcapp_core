import 'dart:convert';

import 'package:harcapp_core/song_book/parse_contrib_email.dart';
import 'package:harcapp_core/song_book/piosenkomat/piosenkomat_data.dart';
import 'package:harcapp_core/song_book/piosenkomat/song_issue.dart';
import 'package:harcapp_core/song_book/song_origin.dart';
import 'package:harcapp_core/song_book/submission/submission_contributor.dart';
import 'package:harcapp_core/song_book/submission/submission_file.dart';
import 'package:harcapp_core/values/people/contributor_ref.dart';
import 'package:harcapp_core/values/people/models.dart';
import 'package:harcapp_core/values/strings.dart';
import 'package:piosenkomat/decide.dart';
import 'package:piosenkomat/classify.dart';
import 'package:piosenkomat/model.dart';
import 'package:piosenkomat/similarity.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  _threads();

  test('kompletna nowa piosenka → kandydat bez zarzutu, ze zgodą, datą i nadawcą', () async {
    final got = classify(msgFrom(await completeEmail()), book: SongbookIndex.empty);
    final song = got.song!;
    expect(got.destination, Destination.candidate);
    expect(got.issues, isEmpty);
    expect(got.submission.kind, SubmissionKind.newSong);
    expect(got.sender, 'jan.testowy@example.com');
    expect(got.title, 'Piosenka testowa XYZ');
    expect(song.contributorData!.acceptedRulesVersion, 'v05.10.2025');
    expect(song.contributorData!.email, 'jan.testowy@example.com');
    expect(song.contributorData!.contributionDate,
        DateTime.parse('2026-09-06T12:00:00+02:00'));
    expect(song.id, startsWith('o!_'));
    expect(song.contribRefs.any((c) => c.emailRef == 'jan.testowy@example.com'), isTrue);
    expect(song.piosenkomatData!.threadId, got.submission.threadId,
        reason: 'po tym przegląd wiąże piosenkę ze zgłoszeniem');
  });

  group('osoba dodająca w `add_pers`:', () {
    Person card(String name) => Person(name: name, druzyna: '88. DW „Wierchy”');

    test('karta bez adresu + nadawca → jedna osoba, nie karta i goły mejl', () async {
      // Tak wysyła apka: karta w `add_pers` bez adresu, adres osobno.
      final song = sampleSong()..contribRefs = [ContributorRef(person: card('Patrycja Dudzinska'))];
      final got = classify(msgFrom(await completeEmail(song: song)), book: SongbookIndex.empty);
      final refs = got.song!.contribRefs;
      expect(refs, hasLength(1), reason: 'druga pozycja z samym mejlem to bug, który irytował przy przeglądzie');
      expect(refs.single.person?.name, 'Patrycja Dudzinska');
      expect(refs.single.emailRef, 'jan.testowy@example.com');
      // Stary format nie mówi, czy nadawca to ta osoba — domysł ma być widać.
      expect(issuesOf(got), contains(SongIssue.guessedContributor));
      expect(got.labels, contains(SongLabel.guessedContributor.label));
    });

    test('plik z sender_is_contributor: karta dostaje adres bez domysłu', () {
      final song = sampleSong()..contribRefs = [ContributorRef(person: card('Patrycja Dudzinska'))];
      final mail = submissionEmail(submissions: [
        SongSubmission(kind: SubmissionKind.newSong, song: song, senderIsContributor: true),
      ]);
      final got = classify(msgFrom(mail.eml), book: SongbookIndex.empty);
      expect(got.song!.contribRefs.single.emailRef, 'jan.testowy@example.com');
      expect(issuesOf(got), isNot(contains(SongIssue.guessedContributor)));
    });

    test('kilka kart bez adresu → uwaga several-contributors, adresu nie doklejamy', () async {
      // Ta sama reguła co przy pliku zgłoszenia: wkład przypisujesz ręcznie.
      final song = sampleSong()..contribRefs = [
        ContributorRef(person: card('Jedna')),
        ContributorRef(person: card('Druga')),
      ];
      final got = classify(msgFrom(await completeEmail(song: song)), book: SongbookIndex.empty);
      expect(issuesOf(got), contains(SongIssue.severalContributors));
      expect(got.labels, contains(SongLabel.severalContributors.label));
      final refs = got.song!.contribRefs;
      expect(refs, hasLength(2), reason: 'bez dodatkowego wpisu z samym mejlem');
      expect(refs.every((c) => c.emailRef == null), isTrue, reason: 'żadna karta nie dostaje adresu na chybił trafił');
      expect(got.song!.contributorData!.email, 'jan.testowy@example.com', reason: 'ślad zgłoszenia zostaje');
    });

    test('karta już z tym adresem → nic nie dokładamy', () async {
      final song = sampleSong()..contribRefs = [
        ContributorRef(person: card('Jan'), emailRef: 'jan.testowy@example.com'),
      ];
      final got = classify(msgFrom(await completeEmail(song: song)), book: SongbookIndex.empty);
      expect(got.song!.contribRefs, hasLength(1));
    });
  });

  group('cechy → uwagi:', () {
    Future<Classified> run(String raw, {SongbookIndex? book}) async =>
        classify(msgFrom(raw), book: book ?? SongbookIndex.empty);

    test('własna wiadomość', () async {
      final got = await run(await completeEmail(userMessage: 'Czy możecie dodać transpozycję?'));
      expect(issuesOf(got), [SongIssue.userMessage]);
      expect(got.submission.userMessage, 'Czy możecie dodać transpozycję?');
    });
    test('brak YouTube', () async {
      final got = await run(await completeEmail(song: sampleSong(yt: null)));
      expect(issuesOf(got), [SongIssue.missingYoutube]);
    });
    test('brak chwytów', () async {
      final got = await run(await completeEmail(song: sampleSong(chords: false)));
      expect(issuesOf(got), contains(SongIssue.missingChords));
    });
    test('brak zgody', () async {
      final got = await run(await completeEmail(withConsent: false));
      expect(issuesOf(got), [SongIssue.noConsent]);
      expect(got.submission.acceptedRulesVersion, isNull);
    });
    test('nadawca = skrzynka HarcApp', () async {
      final got = await run(await completeEmail(from: 'HarcApp <harcapp@gmail.com>'));
      expect(issuesOf(got), [SongIssue.noContributorEmail]);
    });
    test('odpowiedź w wątku nie jest zarzutem', () async {
      final got = await run(await completeEmail(reply: true));
      expect(got.issues, isEmpty);
      expect(got.destination, Destination.candidate);
    });
    test('nie da się sparsować → rejected/unparsable, rzuć okiem', () {
      final got = classify(
        ContribMessage(id: 'x', body: 'Cześć, mam pytanie', subject: 'Cześć'),
        book: SongbookIndex.empty,
      );
      expect(got.destination, Destination.rejectUnparsable);
      expect(got.song, isNull);
      expect(got.title, 'Cześć');
      expect(got.labels, [SongLabel.rejectedUnparsable.label, SongLabel.haveALook.label]);
      expect(got.labels.any(isClosedLabel), isTrue, reason: 'odrzut jest przeczytany');
      expect(got.submission.shape, isNull,
          reason: 'nie zawyża starych kształtów w rozkładzie raportu');
    });
  });

  group('poprawka:', () {
    test('kind z tematu albo bloku, bez missing-*', () async {
      final got = classify(
        msgFrom(await completeEmail(isNew: false, song: sampleSong(yt: null))),
        book: bookWith([sampleSong(lyrics: 'Ala ma kota a kot ma ale\nW lesie gra muzyka i cos jeszcze')]),
      );
      expect(got.submission.kind, SubmissionKind.correction);
      expect(got.submission.correctionMessage, 'poprawka chwytu w refrenie');
      expect(got.destination, Destination.candidate);
      expect(issuesOf(got), isNot(contains(SongIssue.missingYoutube)),
          reason: 'poprawka to diff, nie pełna piosenka');
      expect(pickCorrectionTarget(got.submission)?.id, 'tmp',
          reason: 'bez deklaracji wolno zgadnąć po tytule i tekście');
      expect(pickCorrectionTarget(got.submission)?.guessed ?? false, isTrue);
      expect(issuesOf(got), contains(SongIssue.guessedCorrectionTarget),
          reason: 'domysł nigdy nie udaje danych ze zgłoszenia');
      // Ślad w piosence też musi to nieść — po nim pozna edytor i `review`.
      final data = PiosenkomatData.fromJsonMap(
          got.piosenkomatData().toJsonMap());
      expect(data.correctionTarget, 'tmp');
      expect(data.correctionTargetGuessed, isTrue);
      expect(got.labels, contains(SongLabel.correction.label));
    });
    test('ten sam tytuł, zupełnie inna piosenka → nie zgadujemy', () async {
      // Podmiana idzie po id, a zgłoszenie bez decyzji wchodzi: słaby domysł
      // skasowałby cudzą piosenkę.
      final got = classify(
        msgFrom(await completeEmail(
            isNew: false,
            song: sampleSong(title: 'Barka', lyrics: 'Pan kiedyś stanął nad brzegiem'))),
        book: bookWith([
          sampleSong(title: 'Barka', lyrics: 'Zupełnie co innego o tym samym tytule')
        ]),
      );
      expect(pickCorrectionTarget(got.submission)?.id, isNull);
      expect(pickCorrectionTarget(got.submission)?.guessed ?? false, isFalse);
      expect(issuesOf(got), contains(SongIssue.noTargetInApp));
      expect(issuesOf(got), isNot(contains(SongIssue.guessedCorrectionTarget)));
    });

    group('pochodzenie:', () {
      const shrek = SongOrigin(SongOriginType.animation, 'Shrek');
      SongbookIndex bookWithShrek() => bookWith([sampleSong()..origins = [shrek]]);

      test('poprawka bez pochodzenia (stara apka) bierze je z poprawianej piosenki', () async {
        final got = classify(msgFrom(await completeEmail(isNew: false, song: sampleSong())),
            book: bookWithShrek());
        expect(pickCorrectionTarget(got.submission)?.id, 'tmp');
        expect(got.song!.origins, [shrek], reason: 'podmiana w apce skasowałaby pochodzenie');
        expect(got.submission.appMatch!.similarities.metadataDiff?.fields ?? [],
            isNot(contains(MetadataField.origins)),
            reason: 'brak pochodzenia nie może udawać zmiany');
      });

      test('poprawka z własnym pochodzeniem zostaje przy swoim', () async {
        const film = SongOrigin(SongOriginType.film, 'Igrzyska śmierci');
        final got = classify(
            msgFrom(await completeEmail(isNew: false, song: sampleSong()..origins = [film])),
            book: bookWithShrek());
        expect(got.song!.origins, [film]);
      });

      test('nowa piosenka nie przejmuje pochodzenia podobnej z apki', () async {
        final got = classify(msgFrom(await completeEmail(song: sampleSong())), book: bookWithShrek());
        expect(got.song!.origins, isEmpty);
      });
    });

    test('bez deklaracji, zmieniony tytuł, ten sam tekst → cel zgadnięty', () async {
      // Poprawka może zmieniać tytuł; identyczny tekst to ta sama piosenka.
      final wApce = sampleSong(title: 'Stary tytuł');
      wApce.id = 'o!_stary';
      final got = classify(
        msgFrom(await completeEmail(isNew: false, song: sampleSong(title: 'Nowy tytuł'))),
        book: bookWith([wApce]),
      );
      expect(pickCorrectionTarget(got.submission)?.id, 'o!_stary');
      expect(pickCorrectionTarget(got.submission)?.guessed ?? false, isTrue);
      expect(issuesOf(got), contains(SongIssue.guessedCorrectionTarget));
      expect(issuesOf(got), isNot(contains(SongIssue.noTargetInApp)));
    });

    test('mejl bez pliku: `based_on_song_id` w JSON-ie piosenki to deklaracja celu', () async {
      final song = sampleSong()..basedOnSongId = 'tmp';
      final raw = await completeEmail(isNew: false, song: song);
      final got = classify(msgFrom(raw),
          book: bookWith([sampleSong(lyrics: 'Zupełnie co innego')]));
      expect(got.submission.declaredCorrectionTarget, 'tmp');
      expect(pickCorrectionTarget(got.submission)?.id, 'tmp');
      expect(pickCorrectionTarget(got.submission)?.guessed ?? false, isFalse);
    });

    test('bez deklaracji i bez czego zgadnąć → no-target-in-app', () async {
      final got = classify(msgFrom(await completeEmail(isNew: false)), book: SongbookIndex.empty);
      expect(issuesOf(got), [SongIssue.noTargetInApp]);
      expect(pickCorrectionTarget(got.submission)?.id, isNull);
    });
    test('apka wskazała poprawianą piosenkę → cel z mejla, nie z domysłu', () async {
      // W apce dwie piosenki o tym samym tytule; domysł wskazałby tę bliższą
      // tekstem, deklaracja wskazuje tę właściwą.
      final mylona = sampleSong(lyrics: 'Ala ma kota a kot ma ale\nW lesie gra muzyka');
      mylona.id = 'o!_blisko';
      final wlasciwa = sampleSong(lyrics: 'Zupelnie inny tekst o morzu i zaglach');
      wlasciwa.id = 'o!_wskazana';
      final got = classify(
        msgFrom(await completeEmail(isNew: false, basedOnSongId: 'o!_wskazana')),
        book: bookWith([mylona, wlasciwa]),
      );
      expect(got.submission.declaredCorrectionTarget, 'o!_wskazana');
      expect(pickCorrectionTarget(got.submission)?.id, 'o!_wskazana');
      expect(pickCorrectionTarget(got.submission)?.guessed ?? false, isFalse);
      expect(issuesOf(got), isNot(contains(SongIssue.guessedCorrectionTarget)));
      expect(got.submission.appMatch?.id, 'o!_wskazana',
          reason: 'porównujemy z pierwowzorem wskazanym przez apkę');
      expect(issuesOf(got), isNot(contains(SongIssue.noTargetInApp)));
    });
    test('apka wskazała piosenkę, której nie ma w śpiewniku → no-target-in-app', () async {
      final got = classify(
        msgFrom(await completeEmail(isNew: false, basedOnSongId: 'o!_nie_ma_takiej')),
        book: bookWith([sampleSong(lyrics: 'Ala ma kota a kot ma ale\nW lesie gra muzyka i cos jeszcze')]),
      );
      expect(issuesOf(got), contains(SongIssue.noTargetInApp));
      expect(got.destination, Destination.candidate);
      // Nieistniejące id to brak celu: `review` nie może kazać podmieniać
      // piosenki, której nie ma, i to bez ostrzeżenia.
      expect(pickCorrectionTarget(got.submission)?.id, isNull);
      expect(pickCorrectionTarget(got.submission)?.guessed ?? false, isFalse);
    });
    test('nowa piosenka nie niesie deklaracji celu', () async {
      final got = classify(msgFrom(await completeEmail(basedOnSongId: 'o!_cokolwiek')),
          book: SongbookIndex.empty);
      expect(got.submission.declaredCorrectionTarget, isNull);
      expect(pickCorrectionTarget(got.submission)?.id, isNull);
    });
    test('przerobiona cudza piosenka wysłana jako nowa: JSON-owe id to nie deklaracja', () async {
      // Piosenka własna pamięta pierwowzór w `based_on_song_id`; wysłana jako
      // nowa ma być sprawdzona jak nowa — z najbliższą, nie z pierwowzorem.
      final pierwowzor = sampleSong(title: 'Pierwowzór', lyrics: 'Zupełnie inny tekst o górach');
      pierwowzor.id = 'o!_pierwowzor';
      final wApce = sampleSong();
      wApce.id = 'o!_juz_jest';
      final song = sampleSong()..basedOnSongId = 'o!_pierwowzor';
      final got = classify(msgFrom(await completeEmail(song: song)),
          book: bookWith([pierwowzor, wApce]));
      expect(got.submission.declaredCorrectionTarget, isNull);
      expect(got.submission.appMatch?.id, 'o!_juz_jest');
      expect(got.destination, Destination.rejectAlreadyInApp);
    });
    test('identyczna poprawka bez słowa komentarza → odrzut, nie do pliku', () async {
      // Bez `updateComment`: poprawka, przy której autor nie napisał nic
      // ani w bloku propozycji, ani w dopisku.
      final got = classify(
        msgFrom(await completeEmail(isNew: false, withUpdateComment: false)),
        book: bookWith([sampleSong()]),
      );
      expect(got.destination, Destination.rejectAlreadyInApp);
      expect(got.goesToFile, isFalse);
      expect(got.labels, containsAll([SongLabel.rejectedAlreadyInApp.label, SongLabel.correction.label]));
      expect(got.labels, isNot(contains(SongLabel.haveALook.label)));
    });
    test('identyczna poprawka z propozycją poprawki → odrzut, rzuć okiem', () async {
      // `completeEmail(isNew: false)` wypełnia blok „Propozycja poprawki” —
      // przy `identical` to zwykle cała treść zgłoszenia (autor nie zmienił
      // niczego, bo zmianę opisał słowami). Piosenki nie ma w pliku.
      final got = classify(msgFrom(await completeEmail(isNew: false)),
          book: bookWith([sampleSong()]));
      expect(got.submission.hasUserMessage, isFalse);
      expect(got.submission.correctionMessage, isNotNull);
      expect(got.destination, Destination.rejectAlreadyInApp);
      expect(got.labels, containsAll([SongLabel.rejectedAlreadyInApp.label, SongLabel.haveALook.label, SongLabel.correction.label]));
      expect(got.labels, isNot(contains(SongLabel.needsReview.label)));
    });
    test('identyczna poprawka z dopiskiem → odrzut, rzuć okiem', () async {
      final got = classify(
        msgFrom(await completeEmail(isNew: false, userMessage: 'zostawiam komentarz')),
        book: bookWith([sampleSong()]),
      );
      expect(got.destination, Destination.rejectAlreadyInApp);
      expect(got.labels, containsAll([SongLabel.rejectedAlreadyInApp.label, SongLabel.haveALook.label, SongLabel.correction.label]));
    });
  });

  test('najstarszy kształt: osoba jako kod Darta, piosenka gołym JSON-em', () async {
    const jan = '''RegisteredContributor JAN_TESTOWY = const RegisteredContributor(
  person: Person(
    name: 'Jan Testowy',
    druzyna: '1 WDH',
    srodowisko: Srodowisko.hufiec('ziemi_cieszynskiej', showChoragiew: false),
  ),
  emails: ["jan.testowy@example.com"],
);''';
    final got = classify(msgFrom(await legacyEmail(song: sampleSong(), personCode: jan)), book: SongbookIndex.empty);
    expect(got.submission.shape, ContribEmailShape.legacy);
    expect(got.isClean, isTrue);
    expect(got.song!.title, sampleSong().title);
    expect(got.submission.acceptedRulesVersion, 'v05.10.2025');
    final person = got.submission.registered!.person;
    expect(person.name, 'Jan Testowy');
    expect(person.druzyna, '1 WDH');
    expect(person.srodowisko?.hufiecSlug, 'ziemi_cieszynskiej');
    expect(person.srodowisko?.showChoragiew, isFalse);
    expect(got.submission.registered!.emails, ['jan.testowy@example.com']);
  });

  test('stara apka: kandydat plus kolejka odpowiedzi, sentinel zgody', () async {
    final oldApp = ContribMessage(
      id: 'old',
      subject: 'Piosenka "Piosenka testowa XYZ"',
      from: 'Jan <jan.testowy@example.com>',
      body: 'Dzięki za chęć dzielenia się swoimi piosenkami!\n\n'
          '### Kod piosenki:\n\n'
          '${jsonEncode({'o!_x': sampleSong().toApiJsonMap(withId: false)})}\n',
    );
    final got = classify(oldApp, book: SongbookIndex.empty);
    expect(got.submission.isOldApp, isTrue);
    expect(got.song!.piosenkomatData!.isOldApp, isTrue);
    // Zgoda to osobny fakt od formatu: stara apka o nią nie pytała, więc jej nie ma.
    expect(got.submission.acceptedRulesVersion, isNull);
    expect(issuesOf(got), [SongIssue.noConsent],
        reason: 'stara apka to wiedza o nadawcy, nie zarzut — zarzutem jest brak zgody');
    expect(got.song!.contributorData!.acceptedRulesVersion, kNoConsentRulesVersion);
    expect(got.labels, contains(SongLabel.replyOldApp.label));
  });

  test('emailFromHeader', () {
    expect(emailFromHeader('Jan <Jan.K@Example.com>'), 'jan.k@example.com');
    expect(emailFromHeader('jan@example.com'), 'jan@example.com');
    expect(emailFromHeader('HarcApp'), isNull);
    expect(emailFromHeader(null), isNull);
    expect(emailFromHeader('"jan@stary.pl" <Jan@Nowy.pl>'), 'jan@nowy.pl',
        reason: 'adres jest w nawiasach ostrych, nazwa tylko go przypomina');
  });

  test('wątek z samymi naszymi wiadomościami nie wywraca przebiegu', () {
    // Kopia naszej odpowiedzi w skrzynce, a zgłoszenie autora w archiwum.
    // Wysłana do siebie przychodzi dwa razy: z kolejki i z wysłanych.
    final ours = ContribMessage(
      id: 'o1',
      threadId: 't',
      subject: 'Re: Nowa piosenka: Barka',
      from: 'HarcApp <$kHarcappEmail>',
      body: 'Dorzuć chwyty.\n\n> ### Kod piosenki:\n> cokolwiek',
      date: DateTime.utc(2026, 9, 1),
    );
    final c = classifyBatch([ours, ours], book: bookWith(const [])).single;
    expect(c.destination, Destination.rejectUnparsable);
    expect(c.labels, containsAll([SongLabel.rejectedUnparsable.label, SongLabel.haveALook.label]),
        reason: 'wychodzi z kolejki, a Ty rzucasz okiem');
    expect(c.submission.messages.map((m) => m.id), ['o1']);
  });
}

void _threads() {
  group('wątek = zgłoszenie:', () {
    test('odpowiedź z cytatem to dopisek, nie nowe zgłoszenie', () async {
      final original = msgFrom(await completeEmail(), id: 'm1');
      final replyBody = 'Zapomniałem dodać: refren dwa razy.\n\n'
          '${original.body.split('\n').map((l) => '> $l').join('\n')}';
      final reply = ContribMessage(
        id: 'm2', threadId: 'm1', body: replyBody,
        subject: 'Re: Nowa piosenka', from: original.from,
        date: DateTime.parse('2026-09-07T10:00:00+02:00'),
      );
      final out = classifyBatch([original, reply], book: SongbookIndex.empty);
      expect(out, hasLength(1));
      final c = out.single;
      expect(c.message.id, 'm1', reason: 'cytat nie jest własnym kodem');
      expect(c.submission.messages.map((m) => m.id), ['m1', 'm2']);
      expect(c.submission.userMessage, contains('refren dwa razy'));
      expect(issuesOf(c), [SongIssue.userMessage]);
    });

    test('poprawiona wersja odesłana w wątku wygrywa', () async {
      final original = msgFrom(await completeEmail(song: sampleSong(yt: null)), id: 'm1');
      final fixedRaw = await completeEmail(); // z YouTube'em
      final fixed = ContribMessage(
        id: 'm2', threadId: 'm1', body: msgFrom(fixedRaw).body,
        subject: 'Re: Nowa piosenka', from: original.from,
        date: DateTime.parse('2026-09-07T10:00:00+02:00'),
      );
      final out = classifyBatch([original, fixed], book: SongbookIndex.empty);
      expect(out.single.message.id, 'm2');
      expect(out.single.issues, isEmpty, reason: 'najnowsza z własnym kodem ma YouTube');
      expect(out.single.submission.sentAt, fixed.date);
    });

    test('odpowiedź ze skrzynki HarcApp nie zostaje reprezentantem', () async {
      final original = msgFrom(await completeEmail(), id: 'm1');
      final mine = ContribMessage(
        id: 'm2', threadId: 'm1', body: original.body,
        subject: 'Re: Nowa piosenka', from: 'HarcApp <harcapp@gmail.com>',
        date: DateTime.parse('2026-09-07T10:00:00+02:00'),
      );
      final out = classifyBatch([original, mine], book: SongbookIndex.empty);
      expect(out.single.message.id, 'm1');
      expect(out.single.sender, 'jan.testowy@example.com');
    });

    test('etykiety idą na wszystkie wiadomości wątku', () async {
      final original = msgFrom(await completeEmail(), id: 'm1');
      final reply = ContribMessage(
          id: 'm2', threadId: 'm1', body: 'ok', subject: 'Re', from: original.from);
      final items = classifyBatch([original, reply], book: SongbookIndex.empty);
      expect(items.single.submission.messages, hasLength(2));
    });
  });
}

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../contributor_data.dart';
import '../displayed_song.dart';
import '../song.dart';
import '../song_ids.dart';
import '../song_map_keys.dart';
import '../song_element.dart';
import '../song_origin.dart';
import '../song_text.dart';
import '../song_share_code/song_share_code.dart';
import '../youtube_video_id.dart';
import 'package:harcapp_core/song_book/piosenkomat/piosenkomat_data.dart';
import 'package:harcapp_core/values/people/contributor_ref.dart';
import 'package:harcapp_core/values/people/email.dart';
import 'providers.dart';
import 'widgets/song_part_editor_template/errors.dart';


/// Zmienny szkic piosenki w edytorze: pola tak, jak je wpisano, części jako
/// [SongPart] i ślad piosenkomatu. Piosenką ([Song]) staje się dopiero po
/// sprawdzeniu ([validate]); zapis i odczyt idą przez kodek piosenki
/// ([toMap] to [Song.toMap], [SongDraft.fromMap] to [Song.fromMap]).
class SongDraft{

  String id;
  String title;
  List<String> hidTitles;
  /// Zmieniane przez podmianę listy, nie w miejscu — kopie piosenki ją
  /// współdzielą.
  List<SongOrigin> origins;
  List<String> authors;
  List<String> performers;
  List<String> composers;
  DateTime? releaseDate;
  bool showRelDateMonth;
  bool showRelDateDay;
  List<ContributorRef> contribRefs;
  ContributorData? contributorData;
  String? youtubeVideoId;

  /// Pula z przedrostka id.
  SongPool get pool => SongPool.ofId(id);
  bool get isOwn => pool.isOwn;
  bool get isOfficial => pool.isOfficial;
  bool get isHidden => pool.isHidden;

  String? get youtubeUrl => youtubeUrlOf(youtubeVideoId);

  /// Id z tytułu (i wykonawcy), z przedrostkiem jak dotąd: ukrytej albo
  /// oficjalnej piosenki.
  String idFromTitle({required bool withPerformer}) =>
      (isHidden? SongPool.hidden: SongPool.official).idPrefix +
      songFileName(title, performers, withPerformer: withPerformer);

  List<String> tags;

  /// Ślad piosenkomatu: uwagi z przeglądu zgłoszeń. `null` dla każdej
  /// normalnej piosenki — niepuste znaczy „jeszcze nie wchodzi do apki”.
  PiosenkomatData? piosenkomatData;
  /// `lclId` piosenki, którą ta poprawia — pamięć o pierwowzorze, żeby nie
  /// trzeba go było zgadywać po tytule i tekście. Ustawia je [copyAsCorrection].
  String? basedOnSongId;

  bool hasRefren;
  late SongPart refrenPart;

  List<SongPart> songParts;

  bool get hasChords => content.hasChords;

  void set(SongDraft song){
    this.id = song.id;
    this.title = song.title;
    this.hidTitles = song.hidTitles;
    this.origins = song.origins;
    this.authors = song.authors;
    this.composers = song.composers;
    this.performers = song.performers;
    this.releaseDate = song.releaseDate;
    this.showRelDateMonth = song.showRelDateMonth;
    this.showRelDateDay = song.showRelDateDay;
    this.contribRefs = song.contribRefs;
    this.youtubeVideoId = song.youtubeVideoId;
    this.tags = song.tags.toList();
    this.piosenkomatData = song.piosenkomatData;
    this.contributorData = song.contributorData;
    this.basedOnSongId = song.basedOnSongId;

    this.hasRefren = song.hasRefren;
    this.refrenPart = song.refrenPart;

    this.songParts = song.songParts;
  }

  /// Piosenka ze śpiewnika wzięta do poprawienia: kopia bez id (bo to będzie
  /// osobna, własna piosenka), ale z zapamiętanym pierwowzorem. Dzięki temu
  /// zgłoszenie poprawki niesie źródło, zamiast kazać je komuś zgadywać.
  SongDraft copyAsCorrection() {
    final copied = copy(withId: false);
    copied.basedOnSongId = basedOnSongId ?? id;
    return copied;
  }

  SongDraft({
    required this.id,
    required this.title,
    required this.hidTitles,
    this.origins = const [],
    required this.authors,
    required this.composers,
    required this.performers,
    required this.releaseDate,
    required this.showRelDateMonth,
    required this.showRelDateDay,
    required this.contribRefs,
    required this.contributorData,
    required this.youtubeVideoId,

    required this.tags,
    this.piosenkomatData,
    this.basedOnSongId,

    required this.hasRefren,
    SongPart? refrenPart,

    required this.songParts,
  }){
    this.refrenPart = refrenPart??SongPart.empty(isRefrenTemplate: true);
  }

  static String get newId => const Uuid().v4();

  static SongDraft empty({String? id}) => SongDraft(
    id: id??newId,
    title: '',
    hidTitles: [],
    authors: [],
    composers: [],
    performers: [],
    releaseDate: null,
    showRelDateMonth: true,
    showRelDateDay: true,
    contribRefs: [ContributorRef()],
    contributorData: null,
    youtubeVideoId: null,
    tags: [],
    piosenkomatData: null,
    hasRefren: true,
    refrenPart: SongPart.empty(isRefrenTemplate: true),
    songParts: [],
  );

  /// Szkic z mapy piosenki (jak w `.hrcpsng`): piosenkę czyta kodek
  /// ([Song.fromMap] — jedna reguła, co jest piosenką; stare formaty też
  /// zamienia on), szkic dokłada tylko ślad piosenkomatu.
  factory SongDraft.fromMap(String id, Map map){
    final PiosenkomatData? piosenkomatData = map[SongKeys.PARAM_PIOSENKOMAT]==null?null:
    PiosenkomatData.fromJsonMap(map[SongKeys.PARAM_PIOSENKOMAT] as Map<String, dynamic>);
    return SongDraft.fromSong(Song.fromMap(id, map), piosenkomatData: piosenkomatData);
  }

  /// Szkic z kodu QR ([SongShareCode]); dekodowanie poza wątkiem UI. Rzuca
  /// [FormatException], gdy to nie jest kod piosenki.
  static Future<SongDraft> fromShareCode(String code) async =>
      SongDraft.fromMap(newId, await compute(SongShareCode.decode, code));

  /// Szkic do edycji istniejącej piosenki — bez przejścia przez mapę.
  factory SongDraft.fromSong(Song song, {PiosenkomatData? piosenkomatData}){
    final Song(:header, :content) = song;
    final SongBody body = content.body;
    final SongPart refrenPart = switch(body.refren){
      // Refren zawsze z wcięciem (`shift = true`).
      final refren? => SongPart.from(SongElement(refren.text, refren.chords, true)),
      null => SongPart.empty(isRefrenTemplate: true),
    };
    final List<SongPart> songParts = [
      for(final SongBodyPart part in body.parts)
        ...switch(part){
          SongRefrenRepeat(:final times) => [
            for(int i = 0; i < times; i++) SongPart.from(refrenPart.element),
          ],
          SongStanza(:final text, :final chords, :final shift) => [
            SongPart.from(SongElement(text, chords, shift)),
          ],
        },
    ];

    return SongDraft(
      id: header.id,
      title: header.title,
      // Kopie: szkic zmienia listy w miejscu, a listy Song bywają stałe
      // albo należą do piosenki w pamięci śpiewnika.
      hidTitles: List.of(content.hidTitles),
      origins: List.of(content.origins),
      authors: List.of(content.authors),
      composers: List.of(content.composers),
      performers: List.of(header.performers),
      releaseDate: content.releaseDate,
      showRelDateMonth: content.showRelDateMonth,
      showRelDateDay: content.showRelDateDay,

      contribRefs: List.of(content.contribRefs),
      contributorData: content.contributorData,
      youtubeVideoId: header.youtubeVideoId,

      tags: List.of(header.tags),
      piosenkomatData: piosenkomatData,
      basedOnSongId: content.basedOnSongId,

      hasRefren: body.refren != null,
      refrenPart: refrenPart,

      songParts: songParts,
    );
  }

  /// Kopia bez śladu piosenkomatu — ten opisuje zgłoszenie, nie piosenkę.
  /// [withContributorData] — razem z `contributor_data` (domyślnie bez).
  SongDraft copy({bool withId = true, bool withContributorData = false}) => SongDraft(
    id: withId?id:newId,
    title: title,
    hidTitles: hidTitles,
    origins: origins,
    authors: authors,
    composers: composers,
    performers: performers,
    releaseDate: releaseDate,
    showRelDateMonth: showRelDateMonth,
    showRelDateDay: showRelDateDay,
    contribRefs: contribRefs,
    contributorData: withContributorData?contributorData:null,
    youtubeVideoId: youtubeVideoId,
    tags: tags,
    basedOnSongId: basedOnSongId,
    hasRefren: hasRefren,
    refrenPart: refrenPart,
    songParts: songParts,
  );

  String get text => content.text;
  String get chords => content.chords;

  /// Tekst z bieżących [songParts]. Kolejne wystąpienia refrenu to jedno
  /// [SongRefrenRepeat]. [corrected] — w postaci do zapisu ([toSong]): części
  /// poprawione ([correctPartText], [correctPartChords]), refren wcięty,
  /// pusty refren pominięty razem z powtórzeniami. Bez tego — tak, jak
  /// wpisano (podgląd ma pokazać to, co wpisano).
  SongBody _bodyOf({required bool corrected}){
    SongStanza stanzaOf(SongPart part, {bool? shift}) => corrected?
      SongStanza(correctPartText(part.getText()), correctPartChords(part.chords), shift: shift ?? part.shift):
      SongStanza(part.getText(), part.chords, shift: shift ?? part.shift);

    // Lokalnie — zapis nie zmienia szkicu (pusty refren nie wyłącza
    // `this.hasRefren`, tylko znika z zapisu).
    final bool hasRefren = this.hasRefren && !(corrected && refrenPart.isEmpty);
    final SongStanza? refren = !hasRefren? null:
      stanzaOf(refrenPart, shift: corrected? true: null);
    final List<SongBodyPart> parts = [];
    for(final SongPart part in songParts){
      if(part.element != refrenPart.element)
        parts.add(stanzaOf(part));
      else if(refren == null)
        continue;
      else if(parts.lastOrNull case SongRefrenRepeat(:final times))
        parts.last = SongRefrenRepeat(times + 1);
      else
        parts.add(const SongRefrenRepeat(1));
    }
    return SongBody(refren: refren, parts: parts);
  }

  /// Nagłówek z bieżących pól — tak tę piosenkę pokazałby spis.
  SongHeader get header => asTyped().header;

  /// Piosenka z bieżących pól tak, jak je wpisano — do podglądu i porównań
  /// (podobieństwo). Bez poprawek i bez sprawdzania; treść liczona przy
  /// każdym wołaniu, więc kto potrzebuje nagłówka i treści, bierze je
  /// z jednej piosenki. Do zapisu — [toSong] albo [validate].
  Song asTyped() => _songOf(content);

  /// Piosenka ze szkicu w postaci do zapisu: części poprawione, pusty refren
  /// pominięty ([_bodyOf]), adresy osób dodających znormalizowane
  /// ([_normalizedRef]). Bez sprawdzania — to robi [validate]. [id] — inne
  /// niż szkicu.
  Song toSong({String? id}) => _songOf(_contentOf(_bodyOf(corrected: true), normalizedRefs: true), id: id);

  Song _songOf(SongContent content, {String? id}) => Song(
    id: id ?? this.id,
    title: title.trim(),
    performers: _filled(performers),
    youtubeVideoId: youtubeVideoId,
    tags: tags,
    content: content,
  );

  /// Treść z bieżących części tak, jak je wpisano — liczona przy każdym
  /// odczycie, bo edytor zmienia szkic w miejscu (podgląd na żywo).
  SongContent get content => _contentOf(_bodyOf(corrected: false), normalizedRefs: false);

  SongContent _contentOf(SongBody body, {required bool normalizedRefs}) => SongContent(
    body,
    hidTitles: _filled(hidTitles),
    origins: [for(final origin in origins) if(origin.value.trim().isNotEmpty) origin],
    authors: _filled(authors),
    composers: _filled(composers),
    releaseDate: releaseDate,
    showRelDateMonth: showRelDateMonth,
    showRelDateDay: showRelDateDay,
    contribRefs: [
      for(final ref in contribRefs)
        if(ref.isNotEmpty) normalizedRefs? _normalizedRef(ref): ref,
    ],
    contributorData: contributorData,
    basedOnSongId: basedOnSongId,
  );

  /// Pola edytora bez pustych wpisów — ani w podglądzie, ani w zapisie.
  static List<String> _filled(List<String> texts) =>
      texts.map((text) => text.trim()).where((text) => text.isNotEmpty).toList();

  /// Osoba dodająca do zapisu: adres i klucz przycięte, adres małymi
  /// literami, puste — `null` (jak [ContributorRef.toApiJsonMap]).
  static ContributorRef _normalizedRef(ContributorRef ref) => ContributorRef(
    person: ref.person,
    emailRef: ref.emailRef==null || ref.emailRef!.trim().isEmpty? null: normalizedEmail(ref.emailRef!),
    userKeyRef: ref.userKeyRef==null || ref.userKeyRef!.trim().isEmpty? null: ref.userKeyRef!.trim(),
  );

  /// Piosenka do pokazania (podgląd), bez oceny i transpozycji.
  DisplayedSong get preview => DisplayedSong(asTyped());

  /// Piosenka ze szkicu, sprawdzona: z tytułem i czytana z powrotem kodekiem
  /// ([Song.fromMap] na [code]) — dokładnie taka, jaką zapisze i odczyta
  /// apka. [id] — inne niż szkicu (np. nowa piosenka własna).
  SongDraftValidation validate({String? id}){
    final List<SongDraftError> errors = [
      if(title.trim().isEmpty) SongDraftError.missingTitle,
    ];
    Song? song;
    try{
      song = Song.fromMap(id ?? this.id, jsonDecode(code) as Map);
    } on Object{
      errors.add(SongDraftError.unreadable);
    }
    return SongDraftValidation._(errors.isEmpty? song: null, List.unmodifiable(errors));
  }

  /// Zapis szkicu (jak w `.hrcpsng`, bez id): [toSong] przez kodek
  /// ([Song.toMap]). [withPiosenkomatData] dokłada ślad piosenkomatu.
  /// Domyślnie wyłączone, żeby ślad przeglądu nigdy nie wyciekł do bazy
  /// piosenek — włączają je tylko pliki przebiegu: narzędzie przy kandydatach
  /// i strona przy eksporcie po przeglądzie.
  Map<String, Object?> toMap({bool withPiosenkomatData = false}){
    final Map<String, Object?> map = toSong().toMap();
    final PiosenkomatData? piosenkomatData = this.piosenkomatData;
    if(!withPiosenkomatData || piosenkomatData == null) return map;
    // Zaraz po tagach — tam, gdzie zawsze stał w plikach.
    return {
      for(final MapEntry(:key, :value) in map.entries) ...{
        key: value,
        if(key == SongKeys.PARAM_TAGS) SongKeys.PARAM_PIOSENKOMAT: piosenkomatData.toJsonMap(),
      },
    };
  }

  /// [toMap] w JSON — kod piosenki.
  String get code => jsonEncode(toMap());

  static String correctPartText(String text){

    text = text.replaceAll('  ', ' ');
    List<String> lines = text.split('\n');
    String result = '';

    for(int i=0; i<lines.length; i++){
      String line = lines[i];

      if(line.length == 0){
        if(i < lines.length-1)
          result += '\n';
        continue;
      }

      int removeFromEnd = 0;
      while(
      line.length > removeFromEnd && (
          line[line.length-1-removeFromEnd] == ' ' ||
              line[line.length-1-removeFromEnd] == '.' ||
              line[line.length-1-removeFromEnd] == ',' ||
              line[line.length-1-removeFromEnd] == ':' ||
              line[line.length-1-removeFromEnd] == ';'))
        removeFromEnd++;
      line = line.substring(0, line.length-removeFromEnd);

      int removeFromStart = 0;
      while(line.length > removeFromStart && line[removeFromStart] == ' ')
        removeFromStart++;
      line = line.substring(removeFromStart);

      if(line.isNotEmpty && line[0].toUpperCase() != line[0])
        line = line[0].toUpperCase() + line.substring(1);

      result += line;
      if(i < lines.length-1)
        result += '\n';

    }

    return result.trimRight();
  }

  static String correctPartChords(String text){
    List<String> lines = text.trimRight().split('\n');
    List<String> resultLines = [];
    for(String line in lines)
      resultLines.add(line.trim());

    return resultLines.join("\n");
  }

  bool get isEmpty{
    if(title.trim().isNotEmpty)
      return false;
    if(hidTitles.where((a) => a.trim().isNotEmpty).isNotEmpty)
      return false;
    if(origins.any((o) => o.value.trim().isNotEmpty))
      return false;
    if(authors.where((a) => a.trim().isNotEmpty).isNotEmpty)
      return false;
    if(composers.where((a) => a.trim().isNotEmpty).isNotEmpty)
      return false;
    if(performers.where((a) => a.trim().isNotEmpty).isNotEmpty)
      return false;
    if(releaseDate != null)
      return false;
    if(contribRefs.where((c) => c.isNotEmpty).isNotEmpty)
      return false;
    if(youtubeVideoId != null && youtubeVideoId!.trim().isNotEmpty)
      return false;
    if(tags.isNotEmpty)
      return false;
    if(!refrenPart.isEmpty)
      return false;
    for(SongPart part in songParts)
      if(!part.isEmpty)
        return false;

    return true;

  }

}

/// Czemu szkic nie jest jeszcze piosenką ([SongDraft.validate]).
enum SongDraftError{
  /// Pusty tytuł.
  missingTitle,
  /// Zapis szkicu nie czyta się z powrotem kodekiem ([Song.fromMap]).
  unreadable,
}

/// Wynik [SongDraft.validate]: piosenka albo błędy, nigdy oba.
final class SongDraftValidation{

  /// `null`, gdy są błędy.
  final Song? song;
  final List<SongDraftError> errors;

  const SongDraftValidation._(this.song, this.errors);

  bool get isValid => song != null;

}

class SongPart{

  final SongElement _songElement;
  bool isError;

  String getText({bool withTabs = false}) => _songElement.getText(withTabs: withTabs);
  void setText(String text) => _songElement.text = text;

  SongElement get element => _songElement;

  String get chords => _songElement.chords;
  set chords(String text) => _songElement.chords = text;

  bool get shift => _songElement.shift;
  set shift(bool value) => _songElement.shift = value;

  bool get isEmpty => chords.length==0 && getText().length==0;

  SongPart copy() => SongPart.from(
    element.copy(),
  );

  static SongPart from(SongElement songElement) => SongPart(
      songElement,
      hasAnyErrors(songElement.getText(), songElement.chords)
  );

  static empty({isRefrenTemplate = false}) => SongPart.from(SongElement.empty(isRefrenTemplate: isRefrenTemplate));

  SongPart(this._songElement, this.isError);

  bool isRefren(BuildContext context) =>
      CurrentItemProvider.of(context).song.refrenPart.element == element;

}

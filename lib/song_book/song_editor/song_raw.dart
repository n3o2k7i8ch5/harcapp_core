import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../contributor_data.dart';
import '../song.dart';
import '../song_ids.dart';
import '../song_map_keys.dart';
import '../song_element.dart';
import '../song_origin.dart';
import '../song_reading.dart';
import '../song_text.dart';
import '../song_share_code/song_share_code.dart';
import '../youtube_video_id.dart';
import 'package:harcapp_core/song_book/piosenkomat/piosenkomat_data.dart';
import 'package:harcapp_core/values/people/contributor_ref.dart';
import 'providers.dart';
import 'widgets/song_part_editor_template/errors.dart';


class SongRaw{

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

  void set(SongRaw song){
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
  SongRaw copyAsCorrection() {
    final copied = copy(withId: false);
    copied.basedOnSongId = basedOnSongId ?? id;
    return copied;
  }

  SongRaw({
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

  static SongRaw empty({String? id}) => SongRaw(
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

  static SongRaw parse(String id, String code) =>
      fromApiRespMap(id, jsonDecode(code)[id]);

  /// Piosenka z kodu QR ([SongShareCode]); dekodowanie poza wątkiem UI. Rzuca
  /// [FormatException], gdy to nie jest kod piosenki.
  static Future<SongRaw> fromShareCode(String code) async =>
      fromApiRespMap(newId, await compute(SongShareCode.decode, code));

  static String? ytLinkToVideoId(String? ytLink) => youtubeVideoIdFromLink(ytLink);

  static SongRaw fromApiRespMap(String id, Map respMap){
    // Metadane i tekst czytane tak samo jak w spisie i przy otwarciu
    // piosenki — jedna reguła, co jest piosenką, a co nie (stary format też
    // zamienia kodek).
    final PiosenkomatData? piosenkomatData = respMap[SongKeys.PARAM_PIOSENKOMAT]==null?null:
    PiosenkomatData.fromJsonMap(respMap[SongKeys.PARAM_PIOSENKOMAT] as Map<String, dynamic>);
    return SongRaw.fromSong(Song.fromMap(id, respMap), piosenkomatData: piosenkomatData);
  }

  /// Piosenka do edycji z gotowej [Song] — bez przejścia przez mapę.
  factory SongRaw.fromSong(Song song, {PiosenkomatData? piosenkomatData}){
    final Song(:header, :content) = song;
    final SongBody body = content.body;
    final SongPart refrenPart = switch(body.refren){
      // Refren zawsze wcięty.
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

    return SongRaw(
      id: header.id,
      title: header.title,
      // Kopie: SongRaw zmienia listy w miejscu, a listy Song bywają stałe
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
  SongRaw copy({bool withId = true, bool withContributorData = false}) => SongRaw(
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

  /// Tekst z bieżących [songParts] tak, jak go zapisano — jak w
  /// [toApiJsonMap], ale bez poprawek, żeby podgląd pokazywał to, co wpisano.
  /// Kolejne wystąpienia refrenu to jedno [SongRefrenRepeat].
  SongBody get _body {
    final SongStanza? refren = hasRefren?
      SongStanza(refrenPart.getText(), refrenPart.chords, shift: refrenPart.shift):
      null;
    final List<SongBodyPart> parts = [];
    for(final SongPart part in songParts){
      if(part.element != refrenPart.element)
        parts.add(SongStanza(part.getText(), part.chords, shift: part.shift));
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
  SongHeader get header => _headerWith(hasChords: hasChords);

  /// Piosenka z bieżących pól, treść liczona raz — [header] sam liczy ją dla
  /// `hasChords`, więc kto potrzebuje obu, bierze je stąd.
  Song toSong(){
    final SongContent content = this.content;
    return Song(_headerWith(hasChords: content.hasChords), content);
  }

  SongHeader _headerWith({required bool hasChords}) => SongHeader(
    id: id,
    title: title.trim(),
    performers: _filled(performers),
    youtubeVideoId: youtubeVideoId,
    tags: tags,
    hasChords: hasChords,
  );

  /// Treść z bieżących części — liczona przy każdym odczycie, bo edytor
  /// zmienia piosenkę w miejscu (podgląd na żywo).
  SongContent get content => SongContent(
    _body,
    hidTitles: _filled(hidTitles),
    origins: [for(final origin in origins) if(origin.value.trim().isNotEmpty) origin],
    authors: _filled(authors),
    composers: _filled(composers),
    releaseDate: releaseDate,
    showRelDateMonth: showRelDateMonth,
    showRelDateDay: showRelDateDay,
    contribRefs: contribRefs.where((ref) => ref.isNotEmpty).toList(),
    contributorData: contributorData,
    basedOnSongId: basedOnSongId,
  );

  /// Pola edytora bez pustych wpisów — jak w [toApiJsonMap], żeby podgląd
  /// nie pokazywał pustych etykiet dla niewypełnionych pól.
  static List<String> _filled(List<String> texts) =>
      texts.map((text) => text.trim()).where((text) => text.isNotEmpty).toList();

  /// Piosenka do pokazania (podgląd), bez oceny i transpozycji.
  SongReading get reading {
    final Song(:header, :content) = toSong();
    return SongReading(header, content);
  }

  /// [withPiosenkomatData] wypuszcza ślad piosenkomatu do pliku. Domyślnie
  /// wyłączone, żeby ślad przeglądu nigdy nie wyciekł do bazy piosenek —
  /// włączają je tylko pliki przebiegu: narzędzie przy kandydatach i strona
  /// przy eksporcie po przeglądzie.
  Map toApiJsonMap({bool withId = true, bool withPiosenkomatData = false}){

    Map map = {};
    map[SongKeys.PARAM_TITLE] = title.trim();
    map[SongKeys.PARAM_HID_TITLES] = _filled(hidTitles);
    final origins = [for(final origin in this.origins) if(origin.value.trim().isNotEmpty) origin.toJsonMap()];
    if(origins.isNotEmpty)
      map[SongKeys.PARAM_ORIGINS] = origins;
    map[SongKeys.PARAM_TEXT_AUTHORS] = _filled(authors);
    map[SongKeys.PARAM_COMPOSERS] = _filled(composers);
    map[SongKeys.PARAM_PERFORMERS] = _filled(performers);
    map[SongKeys.PARAM_REL_DATE] = releaseDate?.toIso8601String();
    map[SongKeys.PARAM_SHOW_REL_DATE_MONTH] = showRelDateMonth;
    map[SongKeys.PARAM_SHOW_REL_DATE_DAY] = showRelDateDay;
    map[SongKeys.PARAM_YT_VIDEO_ID] = youtubeVideoId;
    map[SongKeys.PARAM_CONTRIB_REFS] = contribRefs.where((contribRefs) => contribRefs.isNotEmpty)
        .map((contribRefs) => contribRefs.toApiJsonMap()).toList();
    map[SongKeys.PARAM_CONTRIBUTOR_DATA] = contributorData?.toJsonMap();

    map[SongKeys.PARAM_TAGS] = tags;

    if(withPiosenkomatData && piosenkomatData != null)
      map[SongKeys.PARAM_PIOSENKOMAT] = piosenkomatData!.toJsonMap();

    // Bez klucza, gdy piosenka nie powstała z poprawiania — żeby nie zaśmiecać
    // piosenek pisanych od zera.
    if(basedOnSongId != null)
      map[SongKeys.PARAM_BASED_ON_SONG_ID] = basedOnSongId;

    // Lokalnie — serializacja nie może zmieniać piosenki (pusty refren nie
    // wyłącza `this.hasRefren`, tylko znika z wyniku).
    final bool hasRefren = this.hasRefren && !refrenPart.isEmpty;

    if(hasRefren)
      map[SongKeys.PARAM_REFREN] = {
        'text': correctPartText(refrenPart.getText()),
        'chords': correctPartChords(refrenPart.chords),
        'shift': true
      };

    List<Map> parts = [];

    int refCount = 0;
    for (SongPart part in songParts) {

      if(part.element == refrenPart.element) {
        refCount++;
      } else {

        if (hasRefren && refCount > 0) {
          parts.add({'refren': refCount});
          refCount = 0;
        }

        parts.add({
          'text': correctPartText(part.getText()),
          'chords': correctPartChords(part.chords),
          'shift': part.shift
        });
      }
    }

    if(hasRefren && refCount>0)
      parts.add({'refren': refCount});

    map[SongKeys.PARAM_PARTS] = parts;

    if(withId) return {id : map};
    else return map;
  }

  String get code => jsonEncode(toApiJsonMap(withId: false));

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

/*
  static Future<SongRaw> read({@required String id}) async {
    String code = await getSongCode(id);
    return SongRaw.parse(id, code);
  }
  */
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

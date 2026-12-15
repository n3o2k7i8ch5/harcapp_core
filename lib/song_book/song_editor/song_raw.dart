import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../song_content.dart';
import '../contributor_data.dart';
import '../song_header_fields.dart';
import '../song_ids.dart';
import '../song_map_keys.dart';
import '../song_pool.dart';
import '../song_element.dart';
import '../song_origin.dart';
import '../song_header.dart';
import '../song_reading.dart';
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
  bool get isOwn => pool == SongPool.own;
  bool get isOfficial => pool == SongPool.official;
  bool get isHidden => pool == SongPool.hidden;

  String? get youtubeUrl => youtubeUrlOf(youtubeVideoId);
  String get authorsStr => authors.join(', ');
  String get performersStr => performers.join(', ');
  String get composersStr => composers.join(', ');

  String generateFileName({required bool withPerformer}) =>
      songFileName(title, performers, withPerformer: withPerformer);



  /// Id z tytułu (i wykonawcy), z przedrostkiem jak dotąd: `oc!_` albo `o!_`.
  String idFromTitle({required bool withPerformer}) =>
      (isHidden? 'oc!_': 'o!_') + generateFileName(withPerformer: withPerformer);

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

  bool get hasChords => chords.replaceAll('\n', '').replaceAll(' ', '').length!=0;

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
    bool hasRefren = false;

    // Metadane czytane tak samo jak w spisie i przy otwarciu piosenki —
    // jedna reguła, co jest piosenką, a co nie.
    final SongHeaderFields meta = songHeaderFieldsOf(respMap);
    final SongContent metaContent = SongContent.fromSongMap(respMap);
    PiosenkomatData? piosenkomatData = respMap[SongKeys.PARAM_PIOSENKOMAT]==null?null:
    PiosenkomatData.fromJsonMap(respMap[SongKeys.PARAM_PIOSENKOMAT] as Map<String, dynamic>);
    String? basedOnSongId = respMap[SongKeys.PARAM_BASED_ON_SONG_ID] as String?;
    SongPart refrenPart;
    if (respMap.containsKey(SongKeys.PARAM_REFREN)) {
      hasRefren = true;
      Map refrenMap = respMap[SongKeys.PARAM_REFREN];
      refrenPart = SongPart.from(SongElement(refrenMap['text'], refrenMap['chords'], true));
    }else{
      refrenPart = SongPart.empty(isRefrenTemplate: true);
    }

    List<SongPart> songParts = [];
    List<dynamic> partsList = respMap[SongKeys.PARAM_PARTS]??[];
    for (Map partMap in partsList) {
      if (partMap.containsKey('refren'))
        for (int i = 0; i < partMap['refren']; i++)
          songParts.add(SongPart.from(refrenPart.element));
      else
        songParts.add(SongPart.from(SongElement(partMap['text'], partMap['chords'], partMap['shift'])));

    }

    return SongRaw(
      id: id,
      title: meta.title,
      hidTitles: metaContent.hidTitles,
      origins: metaContent.origins,
      authors: metaContent.authors,
      composers: metaContent.composers,
      performers: meta.performers,
      releaseDate: metaContent.releaseDate,
      showRelDateMonth: metaContent.showRelDateMonth,
      showRelDateDay: metaContent.showRelDateDay,

      contribRefs: metaContent.contribRefs,
      contributorData: metaContent.contributorData,
      youtubeVideoId: meta.ytVideoId??youtubeVideoIdFromLink(respMap[SongKeys.PARAM_YT_LINK]),

      tags: meta.tags,
      piosenkomatData: piosenkomatData,
      basedOnSongId: basedOnSongId,

      hasRefren: hasRefren,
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

  String get text{

    String text = '';

    for (SongPart part in songParts) {

      if(!hasRefren && part.element == refrenPart.element)
        continue;

      text += part.getText(withTabs: part.shift);

      int textLines =  part.getText(withTabs: part.shift).split("\n").length;
      int chodsLines = part.chords.split("\n").length;

      for(int j=0; j<chodsLines-textLines; j++)
        text += '\n';

      text += '\n\n';
    }

    if(text.length>0) text = text.substring(0, text.length-2);

    return text;
  }

  String get chords{

    String chords = '';

    for (SongPart part in songParts) {

      if(!hasRefren && part.element == refrenPart.element)
        continue;

      chords += part.chords;

      int textLines =  part.getText(withTabs: part.shift).split("\n").length;
      int chodsLines = part.chords.split("\n").length;

      for(int j=0; j<textLines-chodsLines; j++)
        chords += '\n';

      chords += '\n\n';
    }

    if(chords.length>0) chords = chords.substring(0, chords.length-2);

    return chords;
  }

  /// Części z bieżących [songParts], jak `songPartsOf`: `(tekst, chwyty,
  /// czy refren)`, tekst i chwyty dopełnione do tej samej liczby linii.
  /// Razem dają dokładnie [text] i [chords].
  List<(String, String, bool)> get _parts{
    final List<(String, String, bool)> result = [];
    for(final SongPart part in songParts){
      final bool isRefren = part.element == refrenPart.element;
      if(!hasRefren && isRefren)
        continue;

      String text = part.getText(withTabs: part.shift);
      String chords = part.chords;
      final int textLines = text.split('\n').length;
      final int chordsLines = chords.split('\n').length;
      for(int j=0; j<chordsLines-textLines; j++)
        text += '\n';
      for(int j=0; j<textLines-chordsLines; j++)
        chords += '\n';

      result.add((text, chords, isRefren));
    }
    return result;
  }

  /// Nagłówek z bieżących pól — tak tę piosenkę pokazałby spis.
  SongHeader get header => SongHeader(
    id: id,
    pool: pool,
    title: title.trim(),
    performers: _filled(performers),
    youtubeVideoId: youtubeVideoId,
    tags: tags,
    hasChords: hasChords,
  );

  /// Treść z bieżących części — liczona przy każdym odczycie, bo edytor
  /// zmienia piosenkę w miejscu (podgląd na żywo).
  SongContent get content{
    final List<(String, String, bool)> parts = _parts;
    final String chords = parts.map((p) => p.$2).join('\n\n');
    return SongContent(
      parts: parts,
      text: parts.map((p) => p.$1).join('\n\n'),
      chords: chords,
      hasChords: chords.replaceAll('\n', '').replaceAll(' ', '').isNotEmpty,
      hidTitles: _filled(hidTitles),
      origins: [for(final origin in origins) if(origin.value.trim().isNotEmpty) origin],
      authors: _filled(authors),
      composers: _filled(composers),
      releaseDate: releaseDate,
      showRelDateMonth: showRelDateMonth,
      showRelDateDay: showRelDateDay,
      contribRefs: contribRefs.where((ref) => ref.isNotEmpty).toList(),
      contributorData: contributorData,
    );
  }

  /// Pola edytora bez pustych wpisów — jak w [toApiJsonMap], żeby podgląd
  /// nie pokazywał pustych etykiet dla niewypełnionych pól.
  static List<String> _filled(List<String> texts) =>
      texts.map((text) => text.trim()).where((text) => text.isNotEmpty).toList();

  /// Piosenka do pokazania (podgląd), bez oceny i transpozycji.
  SongReading get reading => SongReading(header, content);

  /// [withPiosenkomatData] wypuszcza ślad piosenkomatu do pliku. Domyślnie
  /// wyłączone, żeby ślad przeglądu nigdy nie wyciekł do bazy piosenek —
  /// włączają je tylko pliki przebiegu: narzędzie przy kandydatach i strona
  /// przy eksporcie po przeglądzie.
  Map toApiJsonMap({bool withId = true, bool withPiosenkomatData = false}){

    Map map = {};
    map[SongKeys.PARAM_TITLE] = title.trim();
    map[SongKeys.PARAM_HID_TITLES] = hidTitles.map((text) => text.trim()).where((text) => text.isNotEmpty).toList();
    final origins = [for(final origin in this.origins) if(origin.value.trim().isNotEmpty) origin.toJsonMap()];
    if(origins.isNotEmpty)
      map[SongKeys.PARAM_ORIGINS] = origins;
    map[SongKeys.PARAM_TEXT_AUTHORS] = authors.map((text) => text.trim()).where((text) => text.isNotEmpty).toList();
    map[SongKeys.PARAM_COMPOSERS] = composers.map((text) => text.trim()).where((text) => text.isNotEmpty).toList();
    map[SongKeys.PARAM_PERFORMERS] = performers.map((text) => text.trim()).where((text) => text.isNotEmpty).toList();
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

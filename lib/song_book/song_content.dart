import 'package:harcapp_core/values/people/contributor_ref.dart';

import 'contributor_data.dart';
import 'song_map_keys.dart';
import 'song_origin.dart';
import 'song_text.dart';

/// Treść piosenki: tekst ([SongText]) i metadane, których nie potrzeba do
/// spisu — tylko otwartej piosence. Czytana na żądanie (`SongRepository.content`).
class SongContent{

  /// Części w kolejności śpiewania — jak [songPartsOf].
  final List<(String, String, bool)> parts;
  final String text;
  /// Chwyty bez transpozycji — przesunięte daje `SongReading.chords`.
  final String chords;
  final bool hasChords;

  final List<String> hidTitles;
  final List<SongOrigin> origins;
  final List<String> authors;
  final List<String> composers;
  final DateTime? releaseDate;
  final bool showRelDateMonth;
  final bool showRelDateDay;
  final List<ContributorRef> contribRefs;
  final ContributorData? contributorData;

  SongContent({
    required this.parts,
    required this.text,
    required this.chords,
    required this.hasChords,
    this.hidTitles = const [],
    this.origins = const [],
    this.authors = const [],
    this.composers = const [],
    this.releaseDate,
    this.showRelDateMonth = true,
    this.showRelDateDay = true,
    this.contribRefs = const [],
    this.contributorData,
  });

  /// Nie `const` — numeracja linii liczy się leniwie ([lineNumList]).
  static final SongContent empty = SongContent(parts: const [], text: '', chords: '', hasChords: false);

  /// Treść z mapy piosenki (jak w `.hrcpsng`). Jedyne miejsce, które czyta
  /// metadane treści — korzystają z niego też `SongHeader.fromSongMap`
  /// i edytor (`SongRaw.fromApiRespMap`), więc wszyscy zgadzają się, co jest
  /// piosenką. Śmieci w listach napisów (np. `null`) wypadają.
  factory SongContent.fromSongMap(Map map) =>
      _withMetaOf(SongText.fromSongMap(map), map);

  static SongContent _withMetaOf(SongText text, Map map) => SongContent(
    parts: text.parts,
    text: text.text,
    chords: text.chords,
    hasChords: text.hasChords,
    hidTitles: songStrings(map[SongKeys.PARAM_HID_TITLES]),
    origins: SongOrigin.listFromJson(map[SongKeys.PARAM_ORIGINS]),
    authors: songStrings(map[SongKeys.PARAM_TEXT_AUTHORS]),
    composers: songStrings(map[SongKeys.PARAM_COMPOSERS]),
    releaseDate: DateTime.tryParse(map[SongKeys.PARAM_REL_DATE]??''),
    showRelDateMonth: map[SongKeys.PARAM_SHOW_REL_DATE_MONTH]??true,
    showRelDateDay: map[SongKeys.PARAM_SHOW_REL_DATE_DAY]??true,
    contribRefs: ((map[SongKeys.PARAM_CONTRIB_REFS]??[]) as List)
        .map<ContributorRef>((ref) => ContributorRef.fromApiRespMap(ref)).toList(),
    contributorData: map[SongKeys.PARAM_CONTRIBUTOR_DATA]==null?
      null:
      ContributorData.fromJsonMap(map[SongKeys.PARAM_CONTRIBUTOR_DATA]),
  );

  String get authorsStr => authors.join(', ');
  String get composersStr => composers.join(', ');

  /// Numer każdej linii [text]; pusta linia ma numer poprzedniej.
  late final List<int> lineNumList = songLineNumList(text);
  /// Numery linii jako tekst do kolumny obok słów; puste linie bez numeru.
  late final String lineNumStr = songLineNumStr(text);
  late final int lineCount = lineNumList.length;

}

bool _isEmptyLine(String line) => line.replaceAll(RegExp(r"\s+\b|\b\s"), '').isEmpty;

/// Numery linii tekstu piosenki — jak [SongContent.lineNumList].
List<int> songLineNumList(String text){
  final List<int> result = [];
  int count = 0;
  for(final String line in text.split('\n'))
    result.add(_isEmptyLine(line)? count: ++count);
  return result;
}

/// Numery linii tekstu piosenki jako tekst — jak [SongContent.lineNumStr].
String songLineNumStr(String text){
  String result = '';
  int count = 0;
  for(final String line in text.split('\n'))
    result += _isEmptyLine(line)? '\n': '\n${++count}';
  if(result.isNotEmpty) result = result.substring(1);
  return result;
}

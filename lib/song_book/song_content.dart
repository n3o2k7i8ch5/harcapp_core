// Bez Fluttera: treść piosenki (do kolumn szukania) liczy też generator
// śpiewnika.

import 'package:harcapp_core/comm_widgets/chord_shifter.dart';
import 'package:harcapp_core/values/people/contributor_ref.dart';

import 'contributor_data.dart';
import 'song_map_keys.dart';
import 'song_origin.dart';
import 'song_text.dart';

/// Treść piosenki: tekst ([SongText]) i metadane, których nie potrzeba do
/// spisu — tylko otwartej piosence. Czytana na żądanie (`SongRepository.content`).
class SongContent extends SongText{

  final List<String> hidTitles;
  final List<SongOrigin> origins;
  final List<String> authors;
  final List<String> composers;
  final DateTime? releaseDate;
  final bool showRelDateMonth;
  final bool showRelDateDay;
  final List<ContributorRef> contribRefs;
  final ContributorData? contributorData;

  SongContent(super.parts, {
    this.hidTitles = const [],
    this.origins = const [],
    this.authors = const [],
    this.composers = const [],
    this.releaseDate,
    this.showRelDateMonth = true,
    this.showRelDateDay = true,
    this.contribRefs = const [],
    this.contributorData,
  }): super.fromParts();

  /// Nie `const` — numeracja linii liczy się leniwie ([lineNumList]).
  static final SongContent empty = SongContent(const []);

  /// Treść z mapy piosenki (jak w `.hrcpsng`). Śmieci w listach napisów
  /// (np. `null`) wypadają; zła osoba dodająca to błąd. Nagłówek razem
  /// z treścią daje `parseSong`.
  factory SongContent.fromSongMap(Map map) => SongContent(
    songPartsOf(map),
    hidTitles: songStrings(map[SongKeys.PARAM_HID_TITLES]),
    origins: SongOrigin.listFromJson(map[SongKeys.PARAM_ORIGINS]),
    authors: songStrings(map[SongKeys.PARAM_TEXT_AUTHORS]),
    composers: songStrings(map[SongKeys.PARAM_COMPOSERS]),
    releaseDate: DateTime.tryParse(map[SongKeys.PARAM_REL_DATE]??''),
    showRelDateMonth: map[SongKeys.PARAM_SHOW_REL_DATE_MONTH]??true,
    showRelDateDay: map[SongKeys.PARAM_SHOW_REL_DATE_DAY]??true,
    contribRefs: songContribRefs(map[SongKeys.PARAM_CONTRIB_REFS]),
    contributorData: map[SongKeys.PARAM_CONTRIBUTOR_DATA]==null?
      null:
      ContributorData.fromJsonMap(map[SongKeys.PARAM_CONTRIBUTOR_DATA]),
  );

  String get authorsStr => authors.join(', ');
  String get composersStr => composers.join(', ');

  /// Numer każdej linii [text]; pusta linia ma numer poprzedniej.
  late final List<int> lineNumList = songLineNumList(text);
  /// Numery linii jako tekst do kolumny obok słów; puste linie bez numeru.
  late final String lineNumStr = songLineNumStr(lineNumList);
  late final int lineCount = lineNumList.length;

  // Ostatnio przesunięte chwyty — strona piosenki czyta je wiele razy.
  (int, String)? _shiftedChords;

  /// Chwyty po transpozycji o [shift]. Bez transpozycji — tak, jak je
  /// zapisano: [ChordShifter] upraszcza nieobsługiwane akordy (`Dadd11` → `D`),
  /// a podgląd w edytorze ma pokazać to, co wpisano.
  String chordsShiftedBy(int shift){
    if(shift == 0) return chords;
    if(_shiftedChords case (final int cachedShift, final String cached) when cachedShift == shift)
      return cached;
    final String shifted = ChordShifter.run(chords, shift);
    _shiftedChords = (shift, shifted);
    return shifted;
  }

}

/// Osoby dodające z mapy piosenki ([SongKeys.PARAM_CONTRIB_REFS]). Wpis,
/// który nie jest mapą — błąd.
List<ContributorRef> songContribRefs(Object? list) => [
  for(final ref in (list??[]) as List)
    ContributorRef.fromApiRespMap(ref as Map<String, dynamic>),
];

bool _isEmptyLine(String line) => line.replaceAll(RegExp(r"\s+\b|\b\s"), '').isEmpty;

/// Numery linii tekstu piosenki — jak [SongContent.lineNumList].
List<int> songLineNumList(String text){
  final List<int> result = [];
  int count = 0;
  for(final String line in text.split('\n'))
    result.add(_isEmptyLine(line)? count: ++count);
  return result;
}

/// [songLineNumList] jako tekst — jak [SongContent.lineNumStr]. Pusta linia
/// to ta, której numer się nie zmienił.
String songLineNumStr(List<int> lineNumList) => [
  for(int i=0; i<lineNumList.length; i++)
    lineNumList[i] == (i == 0? 0: lineNumList[i-1])? '': '${lineNumList[i]}',
].join('\n');


import 'dart:math';

int charToInt(String c) {
  switch (c) {
    case ' ': return 0;
    case 'a': return 1;
    case 'ą': return 2;
    case 'á': return 3;
    case 'b': return 4;
    case 'c': return 5;
    case 'ć': return 6;
    case 'd': return 7;
    case 'e': return 8;
    case 'ę': return 9;
    case 'é': return 10;
    case 'ě': return 11;
    case 'f': return 12;
    case 'g': return 13;
    case 'h': return 14;
    case 'i': return 15;
    case 'í': return 16;
    case 'j': return 17;
    case 'k': return 18;
    case 'l': return 19;
    case 'ł': return 20;
    case 'm': return 21;
    case 'n': return 22;
    case 'ń': return 23;
    case 'o': return 24;
    case 'ó': return 25;
    case 'p': return 26;
    case 'q': return 27;
    case 'r': return 28;
    case 'ř': return 29;
    case 's': return 30;
    case 'ś': return 31;
    case 'š': return 32;
    case 't': return 33;
    case 'u': return 34;
    case 'v': return 35;
    case 'w': return 36;
    case 'x': return 37;
    case 'y': return 38;
    case 'ý': return 39;
    case 'z': return 40;
    case 'ź': return 41;
    case 'ż': return 42;
    case 'ž': return 43;

    case '0': return 44;
    case '1': return 45;
    case '2': return 46;
    case '3': return 47;
    case '4': return 48;
    case '5': return 49;
    case '6': return 50;
    case '7': return 51;
    case '8': return 52;
    case '9': return 53;

    case 'а': return 54;
    case 'б': return 55;
    case 'в': return 56;
    case 'г': return 57;
    case 'ґ': return 58;
    case 'д': return 59;
    case 'ђ': return 60;
    case 'е': return 61;
    case 'є': return 62;
    case 'ё': return 63;
    case 'ж': return 64;
    case 'з': return 65;
    case 'и': return 66;
    case 'і': return 67;
    case 'ї': return 68;
    case 'й': return 69;
    case 'ј': return 70;
    case 'к': return 71;
    case 'л': return 72;
    case 'љ': return 73;
    case 'м': return 74;
    case 'н': return 75;
    case 'њ': return 76;
    case 'о': return 77;
    case 'п': return 78;
    case 'р': return 79;
    case 'с': return 80;
    case 'т': return 81;
    case 'ћ': return 82;
    case 'у': return 83;
    case 'ў': return 84;
    case 'ф': return 85;
    case 'х': return 86;
    case 'ц': return 87;
    case 'ч': return 88;
    case 'џ': return 89;
    case 'ш': return 90;
    case 'щ': return 91;
    case 'ъ': return 92;
    case 'ы': return 93;
    case 'ь': return 94;
    case 'э': return 95;
    case 'ю': return 96;
    case 'я': return 97;

    default: return -1;
  }
}

int compareText(String s1, String s2, {bool replaceStrangeChars = true}){

  if(replaceStrangeChars) {
    RegExp regexp = RegExp(r'[^a-ząáćęéěíłńóřśšýźżž0-9 Ѐ-ӿ]');
    s1 = s1.toLowerCase().replaceAll(regexp, '');
    s2 = s2.toLowerCase().replaceAll(regexp, '');
  }

  for(int i=0; i<min(s1.length, s2.length); i++){

    String c1 = s1[i];
    String c2 = s2[i];

    int int1 = charToInt(c1);
    int int2 = charToInt(c2);

    if(int1 != int2)
      return int1-int2;

  }

  return s1.length - s2.length;
}

String removeNonWordChars(String value, {bool keepSpaces = false}) => value.replaceAll(RegExp(keepSpaces ? r"[^\p{L}\p{N}_ ]" : r"[^\p{L}\p{N}_]", unicode: true), '');

/// Litera ze znakiem diakrytycznym → ta sama bez niego. Same małe: i
/// [remPolChars], i porównywanie tekstów najpierw zmniejszają litery.
/// Celowo krótka: z [remPolChars] powstają id piosenek i porównanie
/// podobieństwa, więc nowa litera zmieniłaby ich wynik. Szukanie składa
/// litery pełniej ([searchableWords]).
const Map<String, String> _diacriticFolds = {
  'ą': 'a', 'á': 'a', 'ć': 'c', 'ę': 'e', 'é': 'e', 'ě': 'e', 'í': 'i', 'ł': 'l', 'ń': 'n', 'ó': 'o',
  'ö': 'o', 'ő': 'o', 'ř': 'r', 'ś': 's', 'š': 's', 'ú': 'u', 'ü': 'u', 'ű': 'u', 'ý': 'y', 'ź': 'z',
  'ż': 'z', 'ž': 'z',
};
final Map<int, int> _diacriticFoldCodes = {
  for(final e in _diacriticFolds.entries) e.key.codeUnitAt(0): e.value.codeUnitAt(0),
};

/// Znak (kod UTF-16) bez znaku diakrytycznego; inne bez zmian.
int foldDiacritic(int codeUnit) => _diacriticFoldCodes[codeUnit] ?? codeUnit;

/// Małymi literami i bez znaków diakrytycznych.
String remPolChars(String string) =>
    String.fromCharCodes(string.toLowerCase().codeUnits.map(foldDiacritic));

String remSpecChars(String string) => string.toLowerCase()
    .replaceAll('.', '')
    .replaceAll(',', '')
    .replaceAll('?', '')
    .replaceAll('!', '')
    .replaceAll('(', '')
    .replaceAll(')', '')
    .replaceAll(':', '')
    .replaceAll(';', '')
    .replaceAll('"', '');

List<String> remPolCharsList(Iterable<String> strings){
  List<String> result = [];
  for(String string in strings)
    result.add(remPolChars(string));

  return result;
}

List<String> remSpecCharsList(Iterable<String> strings){
  List<String> result = [];
  for(String string in strings)
    result.add(remSpecChars(string));

  return result;
}

bool isDigit(String string){
  try {
    int.parse(string);
    return true;
  } on Exception{
    return false;
  }
}

enum SpaceStrategy{
  space,
  underscore,
  remove
}

String simplifyString(String string, {SpaceStrategy spaceStrategy = SpaceStrategy.underscore}){
  string = string.trim();
  string = remPolChars(string);

  String spaceChar;
  switch(spaceStrategy){
    case SpaceStrategy.space:
      spaceChar = ' ';
      break;
    case SpaceStrategy.underscore:
      spaceChar = '_';
      break;
    case SpaceStrategy.remove:
      spaceChar = '';
      break;
  }
  string = string
      .replaceAll(':', spaceChar)
      .replaceAll('-', spaceChar)
      .replaceAll('/', spaceChar)
      .replaceAll(' ', spaceChar);

  if(spaceStrategy == SpaceStrategy.space)
    string = string.replaceAll(RegExp(r" +"), " ");
  else if(spaceStrategy == SpaceStrategy.underscore)
    string = string.replaceAll(RegExp(r"_+"), "_");

  return removeNonWordChars(string, keepSpaces: spaceStrategy == SpaceStrategy.space);

}

String searchableString(String string) => simplifyString(string, spaceStrategy: SpaceStrategy.remove);

/// Mała litera łacińska → litery ASCII: rozkład Unicode (NFKD) bez znaków
/// łączących, a gdzie rozkładu nie ma — zwyczajowy odpowiednik (ł, ø, đ, ħ,
/// ß, æ, œ, þ, ı…). Bloki Latin-1, Latin Extended-A, -B i Additional,
/// ligatury (ﬁ) i cyfry w indeksie górnym i dolnym (⁸, ₂). Bez odpowiednika
/// zostają tylko litery bez łacińskiej podstawy (np. ezh, yogh, kliki); inne
/// pisma (cyrylica) — bez zmian. Wielkich nie ma: [searchableWords] najpierw
/// zmniejsza. Wygenerowane z danych Unicode (Python `unicodedata`).
const Map<String, String> _asciiFolds = {
  'a': 'ªàáâãäåāăąǎǟǡǻȁȃȧḁẚạảấầẩẫậắằẳẵặₐ', 'b': 'ƀƃḃḅḇ', 'c': 'çćĉċčƈȼḉ', 'd': 'ðďđƌȡḋḍḏḑḓ',
  'e': 'èéêëēĕėęěȅȇȩɇḕḗḙḛḝẹẻẽếềểễệₑ', 'f': 'ƒḟ', 'g': 'ĝğġģǥǧǵḡ', 'h': 'ĥħȟḣḥḧḩḫẖₕ',
  'i': 'ìíîïĩīĭįıǐȉȋḭḯỉịⁱ', 'j': 'ĵǰȷɉ', 'k': 'ķĸƙǩḱḳḵₖ', 'l': 'ĺļľŀłƚȴḷḹḻḽₗ', 'm': 'ḿṁṃₘ',
  'n': 'ñńņňŉŋƞǹȵṅṇṉṋⁿₙ', 'o': 'ºòóôõöøōŏőơǒǫǭǿȍȏȫȭȯȱṍṏṑṓọỏốồổỗộớờởỡợₒ', 'p': 'ƥṕṗₚ', 'q': 'ɋ',
  'r': 'ŕŗřȑȓɍṙṛṝṟ', 's': 'śŝşšſșȿṡṣṥṧṩẛẜẝₛ', 't': 'ţťŧƫƭțȶṫṭṯṱẗₜ',
  'u': 'ùúûüũūŭůűųưǔǖǘǚǜȕȗṳṵṷṹṻụủứừửữự', 'v': 'ṽṿỽ', 'w': 'ŵẁẃẅẇẉẘ', 'x': 'ẋẍₓ',
  'y': 'ýÿŷƴȳɏẏẙỳỵỷỹỿ', 'z': 'źżžƶȥɀẑẓẕ', 'ae': 'æǣǽ', 'db': 'ȸ', 'dz': 'ǆǳ', 'ff': 'ﬀ',
  'ffi': 'ﬃ', 'ffl': 'ﬄ', 'fi': 'ﬁ', 'fl': 'ﬂ', 'hv': 'ƕ', 'ij': 'ĳ', 'lj': 'ǉ', 'll': 'ỻ',
  'nj': 'ǌ', 'oe': 'œ', 'oi': 'ƣ', 'ou': 'ȣ', 'qp': 'ȹ', 'ss': 'ß', 'st': 'ﬅﬆ', 'th': 'þ',
  '0': '⁰₀', '1': '¹₁', '2': '²₂', '3': '³₃', '4': '⁴₄', '5': '⁵₅', '6': '⁶₆', '7': '⁷₇',
  '8': '⁸₈', '9': '⁹₉',
};
final Map<int, String> _asciiFoldCodes = {
  for(final MapEntry(key: ascii, value: letters) in _asciiFolds.entries)
    for(final int code in letters.codeUnits) code: ascii,
};

/// Tekst do szukania po słowach (śpiewnik, FTS5): małymi literami, litery
/// łacińskie w ASCII ([_asciiFolds]: „ł” → „l”, „å” → „a”, „ß” → „ss”),
/// słowa z liter i cyfr rozdzielone pojedynczą spacją. Jedna funkcja dla
/// indeksu i frazy — inaczej „żółw” we frazie nie trafiłby w „zolw”
/// w indeksie. Apostrof i ʻokina nie dzielą słowa („don't” → „dont”), znak
/// łączący (ogonek zapisany osobno) znika.
String searchableWords(String string){
  final List<int> folded = [];
  for(final int code in string.toLowerCase().codeUnits)
    switch(code < 0x80? null: _asciiFoldCodes[code]){
      case final String ascii: folded.addAll(ascii.codeUnits);
      case null: folded.add(code);
    }
  return String.fromCharCodes(folded)
      .replaceAll(_wordInnerChars, '')
      .split(_nonWordChars)
      .where((word) => word.isNotEmpty)
      .join(' ');
}

/// To samo co [searchableWords], tylko bez spacji („Żółw Łódź” → „zolwlodz”)
/// — do szukania podciągu w tytułach, nazwach i hasłach poza śpiewnikiem
/// (filtry list), żeby tak samo jak w bazie „zolw” znajdowało „Żółw”.
/// Nie zastępuje [searchableString] tam, gdzie klucz trafia do id czy do
/// porównania podobieństwa.
String searchableCompact(String string) => searchableWords(string).replaceAll(' ', '');

final RegExp _wordInnerChars = RegExp("['’ʼʻ`\\p{M}]", unicode: true);
final RegExp _nonWordChars = RegExp(r'[^\p{L}\p{N}]+', unicode: true);

/// Czy [searchableText] ma słowa [searchablePhrase] jedno po drugim, ostatnie
/// jako początek słowa („ogni” znajduje „ogniska”, „niska” — nie). Oba po
/// [searchableWords]. Tak samo pasuje fraza FTS5 `"…"*`.
bool containsSearchPhrase(String searchableText, String searchablePhrase) =>
    searchableText.startsWith(searchablePhrase) || searchableText.contains(' $searchablePhrase');

/// Liczebnik po polsku: `1 mejl`, `2 mejle`, `5 mejli`, `12 mejli`, `22 mejle`.
String plural(int n, String one, String few, String many) {
  if (n == 1) return '$n $one';
  final unit = n % 10, tens = n % 100;
  if (unit >= 2 && unit <= 4 && (tens < 12 || tens > 14)) return '$n $few';
  return '$n $many';
}

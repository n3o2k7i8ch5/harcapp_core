import 'dart:math';

import 'package:flutter/services.dart';

import '../model/chord_notation.dart';

// Kawałki gramatyki potrzebne przy edycji; to, czym jest akord, mówi
// [chordSymbolPattern].

/// Ostatni znak skończonego akordu (`s` kończy `is`).
const _chordEnd = '(?:$rootLetterPattern|[s\\d+])';

final _chordEndChar = RegExp(_chordEnd);
final _rootLetterChar = RegExp(rootLetterPattern);

/// Krzyżyk bez `s`: `Di`.
final _danglingI = RegExp('${sharpableRootLetterPattern}i(?!s)');

/// Miejsce między stykającymi się akordami: po ostatnim znaku jednego, przed
/// prymą następnego.
final _touching = RegExp('(?<=$_chordEnd)(?=$rootLetterPattern)');

/// Akord z krzyżykiem bez `s`, z końcówką: `Di7`.
final _danglingChord = RegExp(
  '${sharpableRootLetterPattern}i(?!s)$extensionPattern?',
);

final _spaces = RegExp(' {2,}');

/// Akord przyklejony do następnego.
final _chordBeforeChord = RegExp(
  '${chordSymbolPattern()}(?=$rootLetterPattern)',
);

final _leadingSpace = RegExp(r'^ ');
final _trailingSpace = RegExp(r' $');
final _trailingSpaces = RegExp(r' *\n?$');

/// Cały tekst: akordy rozdzielone spacjami i liniami (linia może go też
/// zaczynać, spacja nie). Krzyżyk w trakcie pisania może jeszcze nie mieć
/// `s` (`Ci`). Bez niejednoznacznych podziałów, by odrzucenie nie trwało
/// wykładniczo.
final _validText = RegExp(
  '^(?:\n[ \n]*)?(?:${chordSymbolPattern(sharp: 'is?')}[ \n]*)*\$',
);

/// Formater pola na chwyty: odrzuca to, co nie jest akordem, uzupełnia `Di`
/// do `Dis` i rozdziela spacją stykające się akordy.
class ChordsTextInputFormatter extends TextInputFormatter {
  const ChordsTextInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldVal,
    TextEditingValue newVal,
  ) {
    final newText = newVal.text, oldText = oldVal.text;
    if (!_isValid(newText)) return oldVal;
    if (newText == oldText) return newVal;

    // Gdzie skończyła się zmiana; pole bez zaznaczenia liczy się jako koniec.
    final at =
        newVal.selection.isValid
            ? newVal.selection.start.clamp(0, newText.length)
            : newText.length;

    final removing =
        oldText.length > newText.length ||
        (oldText.length == newText.length &&
            '\n'.allMatches(oldText).length > '\n'.allMatches(newText).length);
    return removing
        ? _afterRemoval(oldText, newText, at)
        : _afterAdd(newText, at);
  }

  /// W [newText] coś wpisano lub wklejono, kończąc na [at].
  TextEditingValue _afterAdd(String newText, int at) {
    String pre = newText.substring(0, at);
    String post = newText.substring(at);

    final befEditLength = pre.length;
    pre = _formatAdd(pre, null, post.isEmpty ? null : post[0]);
    final selDif = pre.length - befEditLength;

    // Wpisany akord styka się z następnym: spacja (cyfra, `+` i `is` należą
    // do wpisanego). Po policzeniu [selDif], więc kursor zostaje za wpisaną
    // literą.
    if (pre.isNotEmpty &&
        post.isNotEmpty &&
        _chordEndChar.hasMatch(pre[pre.length - 1]) &&
        _rootLetterChar.hasMatch(post[0]))
      pre = '$pre ';

    post = _formatAdd(post, pre.isEmpty ? null : pre[pre.length - 1], null);

    return _withCursor(pre + post, at + selDif);
  }

  /// [newText] to [oldText] z czymś usuniętym.
  TextEditingValue _afterRemoval(String oldText, String newText, int at) {
    // Co usunięto: to, co leży między wspólnym początkiem a wspólnym końcem
    // obu tekstów.
    final prefix = _commonPrefixLength(oldText, newText);
    final suffix = _commonSuffixLength(
      oldText.substring(prefix),
      newText.substring(prefix),
    );
    final removed = oldText.substring(prefix, oldText.length - suffix);

    final formatted = _formatRemove(newText, removed);
    // Kursor zostaje tam, dokąd tekst przed nim się nie zmienił.
    return _withCursor(
      formatted,
      min(at, _commonPrefixLength(newText, formatted)),
    );
  }

  static int _commonPrefixLength(String a, String b) {
    final max = min(a.length, b.length);
    int i = 0;
    while (i < max && a.codeUnitAt(i) == b.codeUnitAt(i)) i++;
    return i;
  }

  static int _commonSuffixLength(String a, String b) {
    final max = min(a.length, b.length);
    int i = 0;
    while (i < max &&
        a.codeUnitAt(a.length - 1 - i) == b.codeUnitAt(b.length - 1 - i))
      i++;
    return i;
  }

  /// [text] z kursorem na [offset] przyciętym do długości (sprzątanie mogło
  /// skrócić tekst).
  TextEditingValue _withCursor(String text, int offset) => TextEditingValue(
    text: text,
    selection: TextSelection.collapsed(offset: offset.clamp(0, text.length)),
  );

  /// Porządkuje [text], w który coś wpisano, między znakami [charBef] i
  /// [charAft] (null na końcach pola).
  String _formatAdd(String text, String? charBef, String? charAft) {
    // Spacja wpisana przed spacją jest zbędna; poza tym bez podwójnych spacji.
    if (charAft == ' ')
      text = text.replaceFirst(_trailingSpace, '');
    else
      text = text.replaceAll(_spaces, ' ');

    // Di -> Dis, chyba że `s` stoi zaraz za tekstem.
    text = text.replaceAllMapped(
      _danglingI,
      (match) =>
          match.end == text.length && charAft == 's'
              ? match.group(0)!
              : '${match.group(0)}s',
    );

    // AB -> A B
    text = text.replaceAll(_touching, ' ');

    // '\n ' -> '\n'
    if (charBef != null && !_chordEndChar.hasMatch(charBef))
      text = text.replaceFirst(_leadingSpace, '');

    return text;
  }

  /// Porządkuje [text], z którego usunięto [removed].
  String _formatRemove(String text, String removed) {
    if (removed == '\n')
      // AB => A B (dwie linie stały się jedną)
      text = text.replaceAll(_touching, ' ');
    else
      // Gis0+ A -> Gis0+A -> A (usunięcie spacji usuwa akord przed nią)
      text = text.replaceAll(_chordBeforeChord, '');

    // Dis -> Di (usuń Di, z końcówką, jeśli ją miał)
    text = text.replaceAll(_danglingChord, '');

    text = text.replaceFirst(_trailingSpaces, '');
    text = text.replaceFirst(_leadingSpace, '');
    text = text.replaceAll(_spaces, ' ');

    return text;
  }

  bool _isValid(String value) => _validText.hasMatch(value);
}

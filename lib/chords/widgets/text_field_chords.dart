import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../model/chord_symbol.dart';

// Kawałki gramatyki potrzebne przy edycji; to, czym jest akord, mówi
// [chordSymbolPattern].

/// Prymy, które przyjmują krzyżyk `is` (E, A, B, H — nie).
const _sharpable = '[CcDdFfGg]';

/// Litera, od której zaczyna się akord.
const _rootLetter = '[CcDdEeFfGgAaBbHh]';

/// Końcówka po prymie: cyfra (`7`), plus (`+`, zwiększony) albo oba (`7+`).
const _ending = r'(?:\d\+?|\+)';

/// Ostatni znak skończonego akordu (`s` kończy `is`).
const _chordEnd = r'[CcDdEeFfGgAaBbHhs\d+]';

final _chordEndChar = RegExp(_chordEnd);
final _rootLetterChar = RegExp(_rootLetter);

/// Krzyżyk bez `s`: `Di`.
final _danglingI = RegExp(
  '$_sharpable'
  r'i(?!s)',
);

/// Miejsce między stykającymi się akordami: po ostatnim znaku jednego, przed
/// prymą następnego.
final _touching = RegExp('(?<=$_chordEnd)(?=$_rootLetter)');

/// Akord z krzyżykiem bez `s`, z końcówką: `Di7`.
final _danglingChord = RegExp(
  '$_sharpable'
  r'i(?!s)'
  '(?:$_ending)?',
);

/// Dwie spacje lub więcej z rzędu.
final _spaces = RegExp(' {2,}');

/// Akord przyklejony do następnego.
final _chordBeforeChord = RegExp('${chordSymbolPattern()}(?=$_rootLetter)');

/// Spacja na samym początku i na samym końcu.
final _leadingSpace = RegExp(r'^ ');
final _trailingSpace = RegExp(r' $');

/// Spacje, a po nich może znak nowej linii, na końcu tekstu.
final _trailingSpaces = RegExp(r' *\n?$');

/// Cały tekst: akordy rozdzielone spacjami lub nowymi liniami, które mogą też
/// być na początku (ale nie spacja). Zapisane tak, by nieudane dopasowanie
/// nie próbowało każdego podziału tekstu na akordy i linie (czas
/// wykładniczy).
final _validText = RegExp(
  '^(?:\n[ \n]*)?(?:${chordSymbolPattern(typing: true)}[ \n]*)*\$',
);

/// Pole tekstowe na chwyty: da się wpisać tylko akordy, a w trakcie pisania
/// są rozdzielane pojedynczymi spacjami (zob. [ChordsTextInputFormatter]).
class TextFieldChords extends StatelessWidget {
  final TextStyle? textStyle;
  final StrutStyle? strutStyle;
  final TextEditingController? controller;
  final InputDecoration? decoration;
  final int? minLines;
  final int? maxLines;
  final FocusNode? focusNode;
  final TextInputType? keyboardType;
  final bool expands;
  final ValueChanged<String>? onChanged;
  final bool autofocus;
  final bool enabled;
  final TextAlign textAlign;

  const TextFieldChords({
    this.textStyle,
    this.strutStyle,
    this.controller,
    this.decoration,
    this.minLines,
    this.maxLines,
    this.focusNode,
    this.keyboardType,
    this.expands = false,
    this.onChanged,
    this.autofocus = false,
    this.enabled = true,
    this.textAlign = TextAlign.start,
    super.key,
  });

  @override
  Widget build(BuildContext context) => TextField(
    style: textStyle,
    strutStyle: strutStyle,
    decoration: decoration,
    minLines: minLines,
    maxLines: maxLines,
    focusNode: focusNode,
    controller: controller,
    // Klawiatura „widocznego hasła” chowa podpowiedzi na telefonach, ale w
    // przeglądarce daje jednoliniowy <input>, który gubi nowe linie zaraz po
    // skupieniu pola.
    keyboardType:
        keyboardType ??
        (kIsWeb && maxLines != 1
            ? TextInputType.multiline
            : TextInputType.visiblePassword),
    // Podpowiedzi i autokorekta walczyłyby z formaterem.
    autocorrect: false,
    enableSuggestions: false,
    expands: expands,
    autofocus: autofocus,
    enabled: enabled,
    onChanged: onChanged,
    textAlign: textAlign,
    inputFormatters: const [ChordsTextInputFormatter()],
  );
}

/// Pilnuje, by tekst [TextFieldChords] był listą akordów: odrzuca to, co
/// akordem nie jest, uzupełnia `Di` do `Dis` i rozdziela stykające się
/// akordy.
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

    // Wpisany akord styka się z następnym: spacja między nimi. Cyfra, plus
    // czy „is” za nim należą za to do wpisanego akordu. Dzieje się to po
    // policzeniu różnicy długości, więc kursor zostaje tuż za wpisaną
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

  /// [text] z kursorem na [offset], przyciętym do tekstu: to, co uprzątnięto
  /// za kursorem, mogło skrócić tekst poniżej tej pozycji.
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

    // Di -> Dis
    // (nie wtedy, gdy `s` już jest, zaraz za tym tekstem)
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

    // spacje na końcu
    text = text.replaceFirst(_trailingSpaces, '');

    // spacja na początku
    text = text.replaceFirst(_leadingSpace, '');

    // podwójne spacje
    text = text.replaceAll(_spaces, ' ');

    return text;
  }

  bool _isValid(String value) => _validText.hasMatch(value);
}

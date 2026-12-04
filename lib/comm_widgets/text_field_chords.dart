import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// The grammar of what can be typed, in small pieces; every regexp below is
// built from them.
//
// A chord is a root and an optional ending: `C`, `a`, `Fis`, `B` (B flat),
// `H`, `C7`, `Cis9+`, `C+`. Upper case is major, lower case minor.

/// Roots that take `is` (a sharp); E, A, B, H do not.
const _sharpable = '[CcDdFfGg]';
const _plain = '[EeAaBbHh]';

/// Any letter that starts a chord.
const _rootLetter = '[CcDdEeFfGgAaBbHh]';

/// A finished root: `C`, `Cis`, `E`.
const _root = '(?:$_sharpable(?:is)?|$_plain)';

/// A root as it is typed: the `i` of `is` may be there without the `s` yet
/// (it is completed on the spot).
const _typedRoot = '(?:$_sharpable(?:is?)?|$_plain)';

/// What may follow the root: a digit (`7`), a plus (`+`, augmented) or both
/// (`7+`).
const _ending = r'(?:\d\+?|\+)';

/// A lone plus makes sense only on a major chord (`C+`); on a minor one it
/// does not (`c+`), unlike after a digit (`c7+`).
const _upperTypedRoot = '(?:[CDFG](?:is?)?|[EABH])';

/// A chord as it is typed.
const _typedChord = '(?:$_typedRoot(?:\\d\\+?)?|$_upperTypedRoot\\+)';

/// The last character of a finished chord (`s` ends `is`).
const _chordEnd = r'[CcDdEeFfGgAaBbHhs\d+]';

final _chordEndChar = RegExp(_chordEnd);
final _rootLetterChar = RegExp(_rootLetter);

/// A sharp that lacks its `s`: `Di`.
final _danglingI = RegExp(
  '$_sharpable'
  r'i(?!s)',
);

/// The gap between two chords that touch: after a chord's last character,
/// before the next root.
final _touching = RegExp('(?<=$_chordEnd)(?=$_rootLetter)');

/// A chord left without the `s` of its sharp, with its ending: `Di7`.
final _danglingChord = RegExp(
  '$_sharpable'
  r'i(?!s)'
  '(?:$_ending)?',
);

/// Two or more spaces in a row.
final _spaces = RegExp(' {2,}');

/// A chord stuck to the one after it.
final _chordBeforeChord = RegExp('$_root$_ending?(?=$_rootLetter)');

/// A space at the very start, and at the very end.
final _leadingSpace = RegExp(r'^ ');
final _trailingSpace = RegExp(r' $');

/// Spaces, then maybe a line break, at the end of the text.
final _trailingSpaces = RegExp(r' *\n?$');

/// The whole text: chords separated by spaces or line breaks, which may also
/// come first, but not a space. Written so that a failing match does not try
/// every way of splitting the text into chords and lines (which takes
/// exponential time).
final _validText = RegExp('^(?:\n[ \n]*)?(?:$_typedChord[ \n]*)*\$');

/// A text field for chords: only what is a chord can be typed, and chords
/// are kept apart by single spaces as they are typed (see
/// [ChordsTextInputFormatter]).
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
    // A visible-password keyboard keeps suggestions away on phones, but on
    // the web it makes a single-line <input>, which drops the line breaks
    // as soon as the field is focused.
    keyboardType:
        keyboardType ??
        (kIsWeb && maxLines != 1
            ? TextInputType.multiline
            : TextInputType.visiblePassword),
    // Suggestions and corrections would fight the formatter.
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

/// Keeps the text of a [TextFieldChords] a list of chords: refuses what is not
/// one, completes `Di` to `Dis`, and separates chords that touch.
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

    // Where the edit ended; a field that has no selection yet counts as the end.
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

  /// [newText] has had something typed or pasted, ending at [at].
  TextEditingValue _afterAdd(String newText, int at) {
    String pre = newText.substring(0, at);
    String post = newText.substring(at);

    final befEditLength = pre.length;
    pre = _formatAdd(pre, null, post.isEmpty ? null : post[0]);
    final selDif = pre.length - befEditLength;

    // The chord just typed and the one after it touch: a space between. A
    // digit, a plus or the "is" after it belong to the typed chord instead.
    // This comes after the length difference is counted, so the cursor stays
    // right after the letter that was typed.
    if (pre.isNotEmpty &&
        post.isNotEmpty &&
        _chordEndChar.hasMatch(pre[pre.length - 1]) &&
        _rootLetterChar.hasMatch(post[0]))
      pre = '$pre ';

    post = _formatAdd(post, pre.isEmpty ? null : pre[pre.length - 1], null);

    return _withCursor(pre + post, at + selDif);
  }

  /// [newText] is [oldText] with something taken out.
  TextEditingValue _afterRemoval(String oldText, String newText, int at) {
    // What was removed: what lies between the text the two have in common at
    // the start and at the end.
    final prefix = _commonPrefixLength(oldText, newText);
    final suffix = _commonSuffixLength(
      oldText.substring(prefix),
      newText.substring(prefix),
    );
    final removed = oldText.substring(prefix, oldText.length - suffix);

    final formatted = _formatRemove(newText, removed);
    // The cursor stays where the text before it was left as it was.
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

  /// [text] with the cursor at [offset], kept inside the text: whatever was
  /// tidied away after the cursor may have made the text shorter than it.
  TextEditingValue _withCursor(String text, int offset) => TextEditingValue(
    text: text,
    selection: TextSelection.collapsed(offset: offset.clamp(0, text.length)),
  );

  /// Tidies [text] that has been typed into, between the characters
  /// [charBef] and [charAft] (null at the ends of the field).
  String _formatAdd(String text, String? charBef, String? charAft) {
    // A space typed before a space is one too many; else no double spaces.
    if (charAft == ' ')
      text = text.replaceFirst(_trailingSpace, '');
    else
      text = text.replaceAll(_spaces, ' ');

    // Di -> Dis
    // (not when the `s` is already there, just after this text)
    text = text.replaceAllMapped(
      _danglingI,
      (match) =>
          match.end == text.length && charAft == 's'
              ? match.group(0)!
              : '${match.group(0)}s',
    );

    // AB -> A B
    text = text.replaceAll(_touching, ' ');

    // remove '\n ' -> '\n'
    if (charBef != null && !_chordEndChar.hasMatch(charBef))
      text = text.replaceFirst(_leadingSpace, '');

    return text;
  }

  /// Tidies [text] that [removed] was taken out of.
  String _formatRemove(String text, String removed) {
    if (removed == '\n')
      // AB => A B (two lines became one)
      text = text.replaceAll(_touching, ' ');
    else
      // Gis0+ A -> Gis0+A -> A (taking the space away takes the chord before it)
      text = text.replaceAll(_chordBeforeChord, '');

    // Dis -> Di (remove Di, and its ending if it had one)
    text = text.replaceAll(_danglingChord, '');

    // remove last spaces
    text = text.replaceFirst(_trailingSpaces, '');

    // remove first space
    text = text.replaceFirst(_leadingSpace, '');

    // remove double spaces
    text = text.replaceAll(_spaces, ' ');

    return text;
  }

  bool _isValid(String value) => _validText.hasMatch(value);
}

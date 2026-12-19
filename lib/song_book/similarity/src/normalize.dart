/// Normalizacja tekstu do porównań. Jeden przebieg po znakach zamiast
/// kilkudziesięciu `replaceAll` z `simplifyString` — te same słowa, ok. 4×
/// szybciej, a to był największy koszt budowy indeksu śpiewnika.
library;

import 'package:harcapp_core/comm_classes/text_utils.dart';

final _wordChar = RegExp(r'[\p{L}\p{N}_]', unicode: true);
/// Czy znak spoza ASCII jest literą albo cyfrą — `RegExp` raz na znak, nie
/// raz na wystąpienie.
final Map<int, bool> _isWordChar = {};

/// „Ref.:”, „Refren:”, „1.” na początku wersu — podpisy, nie tekst.
final _label = RegExp(r'^\s*(?:(?:ref(?:ren)?|refrain|chorus)\s*\d*\s*[.:)]+|\d{1,2}[.)](?=\s))\s*',
    caseSensitive: false);
bool _isDigit(int c) => c >= 0x30 && c <= 0x39;

/// „x2”, „2x” — znacznik powtórzenia (szybszy niż RegExp na każdym słowie).
bool _isRepeat(String w) {
  final int len = w.length;
  if (len != 2 && len != 3) return false;
  final int c0 = w.codeUnitAt(0);
  final int cLast = w.codeUnitAt(len - 1);
  if (c0 == 0x78) {
    return _isDigit(w.codeUnitAt(1)) && (len == 2 || _isDigit(cLast));
  }
  if (cLast == 0x78) {
    return _isDigit(c0) && (len == 2 || _isDigit(w.codeUnitAt(1)));
  }
  return false;
}

/// Białe znaki jak w `\s` — współdzielone przez normalizację i układ tekstu.
bool isWhitespace(int c) =>
    c == 0x20 || (c >= 0x09 && c <= 0x0d) ||
    c == 0xa0 || c == 0x1680 || (c >= 0x2000 && c <= 0x200a) || c == 0x2028 || c == 0x2029 ||
    c == 0x202f || c == 0x205f || c == 0x3000 || c == 0xfeff;

/// Separatory słów: białe znaki (te same, co `\s`) oraz `:`, `-`, `/`.
bool _isSeparator(int c) =>
    c == 0x3a || c == 0x2d || c == 0x2f || isWhitespace(c);

/// Czy linia może zaczynać się od podpisu ([_label]): `r`/`R`, `c`/`C` albo cyfra.
bool _mayStartWithLabel(String line) {
  for (int i = 0; i < line.length; i++) {
    final int c = line.codeUnitAt(i);
    if (isWhitespace(c)) continue;
    return c == 0x72 || c == 0x52 || c == 0x63 || c == 0x43 || (c >= 0x30 && c <= 0x39);
  }
  return false;
}

/// Słowa jednej linii: małe litery, bez znaków diakrytycznych, bez
/// interpunkcji. `:`, `-`, `/` i białe znaki dzielą słowa, reszta
/// interpunkcji znika bez śladu („a,b” → „ab”) — tak samo jak
/// w wyszukiwarce. Bez podpisów zwrotek i znaczników powtórzeń.
List<String> lineWords(String line) {
  final String trimmed = _mayStartWithLabel(line) ? line.replaceFirst(_label, '') : line;
  final String s = trimmed.toLowerCase();
  final List<String> out = <String>[];
  final StringBuffer buf = StringBuffer();
  void flush() {
    if (buf.isEmpty) return;
    final String w = buf.toString();
    buf.clear();
    if (!_isRepeat(w)) out.add(w);
  }

  for (int i = 0; i < s.length; i++) {
    final int raw = s.codeUnitAt(i);
    final int c = raw < 0x80 ? raw : foldDiacritic(raw);
    if ((c >= 0x61 && c <= 0x7a) || (c >= 0x30 && c <= 0x39) || c == 0x5f) {
      buf.writeCharCode(c);
    } else if (_isSeparator(c)) {
      flush();
    } else if (c >= 0x80) {
      // Surogaty (znaki spoza BMP) przepuszczamy — nie da się ich ocenić po
      // połówce, a w tekstach piosenek to i tak emotki.
      final bool word = (c >= 0xd800 && c <= 0xdfff) ||
          _isWordChar.putIfAbsent(c, () => _wordChar.hasMatch(String.fromCharCode(c)));
      if (word) buf.writeCharCode(c);
    }
  }
  flush();
  return out;
}

/// Zbiór słów całego tekstu — do szukania kandydatów i do testów.
Set<String> textWords(String text) => {
      for (final line in text.split('\n')) ...lineWords(line),
    };

/// Białe znaki zbite do jednej spacji, brzegi przycięte. Nic więcej — do
/// porównań „dosłownie równe”.
String squash(String s) {
  final StringBuffer buf = StringBuffer();
  bool started = false;
  bool pendingSpace = false;
  for (int i = 0; i < s.length; i++) {
    final int c = s.codeUnitAt(i);
    if (isWhitespace(c)) {
      if (started) pendingSpace = true;
    } else {
      if (pendingSpace) {
        buf.writeCharCode(0x20);
        pendingSpace = false;
      }
      buf.writeCharCode(c);
      started = true;
    }
  }
  return buf.toString();
}

String pct(double score) => '${(score * 100).round()}%';

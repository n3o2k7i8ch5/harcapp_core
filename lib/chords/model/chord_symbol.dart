/// Pojedynczy akord w zapisie śpiewnika: co nim jest i jak go przesunąć.
library;

import 'chord_name.dart';

/// Regexp (bez kotwic) akordu w zapisie śpiewnika: pryma jak w [chordRoots]
/// (wielka litera — dur, mała — moll), po niej opcjonalnie cyfra i `+`
/// (`C`, `cis7`, `Fis9+`). Samotny `+` (zwiększony) tylko przy durze: `C+`,
/// nie `c+`.
///
/// [typing] — wersja dla pola w trakcie pisania: krzyżyk może być jeszcze bez
/// `s` (`Ci`).
String chordSymbolPattern({bool typing = false}) {
  final sharp = typing ? '(?:is?)?' : '(?:is)?';
  return '(?:(?:[CDFG]$sharp|[EABH])(?:\\d\\+?|\\+)?'
      '|(?:[cdfg]$sharp|[eabh])(?:\\d\\+?)?)';
}

final RegExp _chordSymbol = RegExp('^${chordSymbolPattern()}\$');

// Cyfra i `+` na końcu akordu: `7+` w `Cis7+`.
final RegExp _suffix = RegExp(r'\d?\+?$');

// Moll zapisany po angielsku: `Am`, `Esm7`, ale nie `Amaj7`.
final RegExp _englishMinor = RegExp(r'^[A-H](?:is|es|s(?!us))?m(?!aj)');

/// Akord w zapisie śpiewnika: pryma, dur lub moll i końcówka.
class ChordSymbol {
  /// Wysokość prymy (C = 0).
  final int root;

  /// Moll (w zapisie: pryma małą literą).
  final bool minor;

  /// Cyfra i `+` po prymie (`7`, `9+`); pusta, gdy ich nie ma.
  final String suffix;

  const ChordSymbol._(this.root, {required this.minor, this.suffix = ''});

  /// Akord zapisany według [chordSymbolPattern]; `null` dla innego tekstu.
  static ChordSymbol? tryParse(String token) {
    if (!_chordSymbol.hasMatch(token)) return null;
    return ChordSymbol._(
      rootPitchClass(token)!,
      minor: _startsLowerCase(token),
      suffix: _suffix.stringMatch(token)!,
    );
  }

  /// Sama pryma akordu zapisanego dowolnie, z zachowaniem wysokości i trybu:
  /// `Dadd11` → `D`, `Es` → `Dis`, `Am7` → `a`. `null`, gdy [token] nie
  /// zaczyna się od prymy (`x2`, `|`).
  static ChordSymbol? tryParseRoot(String token) {
    final root = rootPitchClass(token);
    if (root == null) return null;
    final minor = _startsLowerCase(token) || _englishMinor.hasMatch(token);
    return ChordSymbol._(root, minor: minor);
  }

  static bool _startsLowerCase(String token) =>
      token[0] != token[0].toUpperCase();

  /// Ten akord przesunięty o [shift] półtonów (także ujemnie).
  String transposed(int shift) =>
      chordRootName(root + shift, minor: minor) + suffix;
}

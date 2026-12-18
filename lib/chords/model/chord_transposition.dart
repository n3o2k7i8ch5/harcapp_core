/// Transpozycja zapisu chwytów piosenki.
library;

import 'chord_symbol.dart';

/// [chords] — akordy rozdzielone spacjami, w liniach — przesunięte o [shift]
/// półtonów (także ujemnie). Akord spoza zapisu śpiewnika zostaje
/// uproszczony do prymy (`Dadd11` → `D`), a to, co akordem nie jest (`x2`,
/// `|`), zostaje bez zmian. Linie są przycinane, a odstępy między akordami
/// skracane do jednej spacji.
String transposeChords(String chords, int shift) => chords
    .split('\n')
    .map(
      (line) => line
          .trim()
          .split(' ')
          .where((token) => token.isNotEmpty)
          .map((token) => _transposed(token, shift))
          .join(' '),
    )
    .join('\n');

String _transposed(String token, int shift) =>
    (ChordSymbol.tryParse(token) ?? ChordSymbol.tryParseRoot(token))
        ?.transposed(shift) ??
    token;

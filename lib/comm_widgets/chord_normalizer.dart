import 'package:harcapp_core/comm_classes/text_utils.dart';

import '../chords/model/chord_name.dart';

// Zamienia nieobsługiwane akordy (np. "Dadd11", "Gsus4") na podstawowy stopień
// ("D", "G"). ChordDraw rozumie tylko: <stopień><opcjonalna cyfra><opcjonalny '+'>.

// Stopnie małą literą, dłuższe najpierw (dłuższe dopasowanie wygrywa: "cis" przed "c").
final List<String> _roots = [for (final r in chordRoots) r.toLowerCase()]
  ..sort((a, b) => b.length.compareTo(a.length));

String _capitalize(String s) =>
    s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';

// Dokładny stopień, małą literą lub z wielkiej pierwszej (jak akceptuje ChordDraw).
bool _isExactRoot(String chord) {
  String lower = chord.toLowerCase();
  if (!_roots.contains(lower)) return false;
  return chord == lower || chord == _capitalize(lower);
}

// Czy token mieści się w obsługiwanej whitelisie.
bool isChordSupported(String token) {
  String chord = token;
  if (chord.isEmpty) return false;

  if (chord.endsWith('+')) chord = chord.substring(0, chord.length - 1);
  if (chord.isEmpty) return false;

  if (isDigit(chord.substring(chord.length - 1))) {
    chord = chord.substring(0, chord.length - 1);
  }
  if (chord.isEmpty) return false;

  return _isExactRoot(chord);
}

// Sam stopień, z zachowaniem dur/moll wg pierwszej litery. Nierozpoznany -> bez zmian.
String baseChord(String token) {
  if (token.isEmpty) return token;

  String lower = token.toLowerCase();

  final root = _roots.where(lower.startsWith).firstOrNull;
  if (root == null) return token;

  bool isDur = token.substring(0, 1) == token.substring(0, 1).toUpperCase();
  return isDur ? _capitalize(root) : root;
}

String normalizeChord(String token) =>
    isChordSupported(token) ? token : baseChord(token);

// Cały zapis akordów; \S+ zostawia spacje i nowe linie (separatory ChordShiftera).
String normalizeChords(String chordsString) =>
    chordsString.replaceAllMapped(
      RegExp(r'\S+'),
      (m) => normalizeChord(m.group(0)!),
    );

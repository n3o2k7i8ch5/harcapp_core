/// Odcisk piosenki: wszystko, czego potrzebują porównania, liczone raz.
library;

import 'dart:typed_data';

import 'package:harcapp_core/comm_classes/text_utils.dart';
import 'package:harcapp_core/song_book/song.dart';

import 'chords.dart';
import 'evidence.dart' show MetadataField;
import 'normalize.dart';

/// Jeden wers po normalizacji — jednostka porównania tekstu.
class ProfileLine {
  final String text;
  /// Trigramy znaków `' $text '`, każdy spakowany w liczbę (3 × 16 bitów —
  /// mieści się w liczbie z JS-a), posortowane, bez powtórzeń.
  final List<int> trigrams;
  /// Ile ten wers znaczy przy liczeniu pokrycia: jego długość, a przy
  /// wokalizie („laj la laj la”, „na na na”, „aleluja aleluja”) — zero.
  /// Inaczej takie wersy łączą wszystko ze wszystkim.
  final double weight;

  ProfileLine(this.text)
      : trigrams = trigramsOf(text),
        weight = _isVocalization(text) ? 0 : text.length.toDouble();

  static bool _isVocalization(String text) {
    final int len = text.length;
    if (len == 0) return true;
    int firstEnd = text.indexOf(' ');
    // Jedno słowo → mniej niż 2 różne słowa.
    if (firstEnd < 0) return true;
    bool hasLong = firstEnd >= 4;
    bool hasDistinct = false;
    int start = firstEnd + 1;
    while (start <= len) {
      int end = text.indexOf(' ', start);
      if (end < 0) end = len;
      final int wLen = end - start;
      if (wLen >= 4) hasLong = true;
      if (!hasDistinct) {
        if (wLen != firstEnd) {
          hasDistinct = true;
        } else {
          for (int k = 0; k < firstEnd; k++) {
            if (text.codeUnitAt(k) != text.codeUnitAt(start + k)) {
              hasDistinct = true;
              break;
            }
          }
        }
      }
      if (hasLong && hasDistinct) return false;
      if (end == len) break;
      start = end + 1;
    }
    return true;
  }
}

/// Dwa sąsiednie wersy (w kolejności z tekstu) jako jeden — na wersy
/// sklejone albo rozbite inaczej niż w drugiej piosence.
class LineWindow {
  final List<int> trigrams;
  /// Numery wersów w [SongSimilarityProfile.lines].
  final int first, second;
  LineWindow.fromLines(ProfileLine a, ProfileLine b, this.first, this.second)
      : trigrams = _mergeWindowTrigrams(a, b);
}

/// Scalenie trigramów `' ${a.text} '` i `' ${b.text} '` oraz jedynego nowego
/// trigramu na styku (ostatni znak [a], spacja, pierwszy znak [b]) bez
/// ponownego sortowania.
List<int> _mergeWindowTrigrams(ProfileLine a, ProfileLine b) {
  final List<int> ta = a.trigrams;
  final List<int> tb = b.trigrams;
  final int bridge =
      (a.text.codeUnitAt(a.text.length - 1) * 65536 + 0x20) * 65536 +
      b.text.codeUnitAt(0);
  final List<int> out = <int>[];
  int i = 0, j = 0;
  bool bridgeDone = false;

  void emit(int v) {
    if (!bridgeDone && v >= bridge) {
      if (v > bridge) out.add(bridge);
      bridgeDone = true;
    }
    out.add(v);
  }

  while (i < ta.length && j < tb.length) {
    final int x = ta[i], y = tb[j];
    if (x == y) {
      emit(x);
      i++;
      j++;
    } else if (x < y) {
      emit(x);
      i++;
    } else {
      emit(y);
      j++;
    }
  }
  while (i < ta.length) {
    emit(ta[i++]);
  }
  while (j < tb.length) {
    emit(tb[j++]);
  }
  if (!bridgeDone) out.add(bridge);
  return out;
}

/// Odwrócony indeks trigramów wersów jednej piosenki: posortowane unikalne
/// trigramy i płaskie listy numerów wersów do szybkiego scalania w `alignLines`.
class LineTrigramIndex {
  final List<int> trigrams;
  final Int32List offsets;
  final Int32List lineIds;
  final Int32List lineLengths;

  LineTrigramIndex._(this.trigrams, this.offsets, this.lineIds, this.lineLengths);

  factory LineTrigramIndex.of(List<ProfileLine> lines) {
    final int n = lines.length;
    final Int32List lineLengths = Int32List(n);
    int total = 0;
    for (int i = 0; i < n; i++) {
      final int len = lines[i].trigrams.length;
      lineLengths[i] = len;
      total += len;
    }
    if (total == 0) {
      return LineTrigramIndex._(const <int>[], Int32List(1), Int32List(0), lineLengths);
    }

    // Każdy wers ma już posortowane trigramy — scalamy je warstwami (bottom-up
    // merge) bez słownika i bez pełnego sortowania.
    List<int> curT = List<int>.filled(total, 0);
    Int32List curL = Int32List(total);
    final Int32List runs = Int32List(n + 1);
    int runCount = 0;
    int pos = 0;
    for (int i = 0; i < n; i++) {
      final List<int> ts = lines[i].trigrams;
      if (ts.isEmpty) continue;
      runs[runCount++] = pos;
      for (int j = 0; j < ts.length; j++) {
        curT[pos] = ts[j];
        curL[pos] = i;
        pos++;
      }
    }
    runs[runCount] = total;

    if (runCount > 1) {
      List<int> nxtT = List<int>.filled(total, 0);
      Int32List nxtL = Int32List(total);
      while (runCount > 1) {
        int nextRunCount = 0;
        for (int r = 0; r < runCount; r += 2) {
          final int aStart = runs[r];
          final int aEnd = runs[r + 1];
          runs[nextRunCount++] = aStart;
          if (r + 1 == runCount) {
            for (int k = aStart; k < aEnd; k++) {
              nxtT[k] = curT[k];
              nxtL[k] = curL[k];
            }
            break;
          }
          final int bEnd = runs[r + 2];
          int a = aStart, b = aEnd, out = aStart;
          while (a < aEnd && b < bEnd) {
            if (curT[a] <= curT[b]) {
              nxtT[out] = curT[a];
              nxtL[out] = curL[a];
              a++;
            } else {
              nxtT[out] = curT[b];
              nxtL[out] = curL[b];
              b++;
            }
            out++;
          }
          while (a < aEnd) {
            nxtT[out] = curT[a];
            nxtL[out] = curL[a];
            a++;
            out++;
          }
          while (b < bEnd) {
            nxtT[out] = curT[b];
            nxtL[out] = curL[b];
            b++;
            out++;
          }
        }
        runs[nextRunCount] = total;
        runCount = nextRunCount;
        final List<int> tmpT = curT;
        curT = nxtT;
        nxtT = tmpT;
        final Int32List tmpL = curL;
        curL = nxtL;
        nxtL = tmpL;
      }
    }

    int uniqueCount = 1;
    for (int k = 1; k < total; k++) {
      if (curT[k] != curT[k - 1]) uniqueCount++;
    }
    final List<int> trigrams = List<int>.filled(uniqueCount, 0);
    final Int32List offsets = Int32List(uniqueCount + 1);
    trigrams[0] = curT[0];
    int u = 0;
    for (int k = 1; k < total; k++) {
      if (curT[k] != curT[k - 1]) {
        u++;
        trigrams[u] = curT[k];
        offsets[u] = k;
      }
    }
    offsets[uniqueCount] = total;
    return LineTrigramIndex._(trigrams, offsets, curL, lineLengths);
  }
}

List<int> trigramsOf(String text) {
  final int n = text.length;
  if (n == 0) return <int>[];
  if (n == 1) {
    return <int>[(0x20 * 65536 + text.codeUnitAt(0)) * 65536 + 0x20];
  }
  final List<int> out = List<int>.filled(n, 0, growable: true);
  int prev = text.codeUnitAt(0);
  int cur = text.codeUnitAt(1);
  out[0] = (0x20 * 65536 + prev) * 65536 + cur;
  for (int i = 2; i < n; i++) {
    final int next = text.codeUnitAt(i);
    out[i - 1] = (prev * 65536 + cur) * 65536 + next;
    prev = cur;
    cur = next;
  }
  out[n - 1] = (prev * 65536 + cur) * 65536 + 0x20;
  out.sort();
  int w = 0;
  for (int i = 0; i < out.length; i++) {
    if (i == 0 || out[i] != out[i - 1]) out[w++] = out[i];
  }
  out.length = w;
  return out;
}

/// Sylaby ≈ grupy samogłosek po zdjęciu ogonków: „się” i „nie” to jedna.
int _syllables(String line) {
  var n = 0;
  var inVowel = false;
  for (var i = 0; i < line.length; i++) {
    final c = line.codeUnitAt(i);
    // a e i o u y
    final vowel = c == 0x61 || c == 0x65 || c == 0x69 || c == 0x6f || c == 0x75 || c == 0x79;
    if (vowel && !inVowel) n++;
    inVowel = vowel;
  }
  return n;
}

/// Piosenka sprowadzona do tego, co potrzebne do porównań. Liczona
/// z nagłówka i treści ([SongSimilarityProfile.of]) — tak samo dla piosenki
/// z bazy, z pliku i ze szkicu w edytorze, więc moduł nie zależy ani od
/// edytora, ani od Fluttera.
///
/// Słowa liczą się od razu (potrzebuje ich indeks), wersy, chwyty i metrum
/// dopiero przy pierwszym porównaniu: indeks śpiewnika porównuje
/// z pojedynczymi kandydatami, więc większość piosenek nigdy ich nie
/// potrzebuje. Nagłówek i treść są niezmienne, więc odcisk dalej opisuje
/// piosenkę z chwili, w której go policzono.
class SongSimilarityProfile {
  final String id;
  final String title;
  /// Tytuł główny po normalizacji jak w wyszukiwarce.
  final String titleKey;
  /// Tytuł główny i ukryte po normalizacji jak w wyszukiwarce.
  final Set<String> titleKeys;
  /// Film YouTube — ten sam znaczy to samo nagranie.
  final String youtubeId;
  final Map<MetadataField, String> metadata;
  final String _rawText;
  final String _rawChords;
  /// Znormalizowane wersy w kolejności z tekstu, z powtórzeniami (refren).
  final List<String> _ordered;
  /// Wszystkie słowa tekstu.
  final Set<String> words;

  SongSimilarityProfile._(this.id, this.title, this.titleKey, this.titleKeys, this.youtubeId, this.metadata,
      this._rawText, this._rawChords, List<List<String>> orderedWords)
      : _ordered = [for (final w in orderedWords) w.join(' ')],
        words = {for (final w in orderedWords) ...w};

  factory SongSimilarityProfile.of(Song song) {
    final Song(:header, :content) = song;
    final text = content.text;
    final titleKey = searchableString(header.title);
    return SongSimilarityProfile._(
      header.id,
      header.title,
      titleKey,
      {
        titleKey,
        for (final h in content.hidTitles) searchableString(h),
      }..remove(''),
      (header.youtubeVideoId ?? '').trim(),
      {
        MetadataField.title: header.title.trim(),
        MetadataField.hidTitles: _list(content.hidTitles),
        // Tylko jako opis, nie jako tytuł: wspólna bajka to nie ta sama piosenka.
        MetadataField.origins: _list([for (final o in content.origins) o.text]),
        MetadataField.authors: _list(content.authors),
        MetadataField.composers: _list(content.composers),
        MetadataField.performers: _list(header.performers),
        MetadataField.releaseDate: content.releaseDate?.toIso8601String() ?? '',
        MetadataField.youtube: (header.youtubeVideoId ?? '').trim(),
        MetadataField.tags: _list(header.tags),
      },
      text,
      content.chords,
      [
        for (final line in text.split('\n'))
          if (lineWords(line) case final words when words.isNotEmpty) words,
      ],
    );
  }

  /// Normalizacja tylko techniczna: `null == []`, przycięte brzegi.
  ///
  /// Sklejamy bajtem zerowym, nie spacją: separator musi być czymś, czego
  /// żadne pole nie zawiera, bo inaczej `['Jan Kowalski']` i `['Jan',
  /// 'Kowalski']` wychodzą na to samo. Zapis `\x00`, a nie goły bajt w pliku —
  /// ten robił z tego źródła plik binarny dla gita i reszty narzędzi.
  static String _list(List<String> l) =>
      [for (final e in l) e.trim()].where((e) => e.isNotEmpty).join('\x00');

  /// Tekst po zbiciu białych znaków — do „dosłownie równe”.
  late final String text = squash(_rawText);
  /// Chwyty po zbiciu białych znaków; wielkość liter zostaje (`a` ≠ `A`).
  late final String chords = squash(_rawChords);

  /// Tekst z układem, jaki widać w apce: wersy, puste linie między zwrotkami,
  /// wcięcia (refren). [text] go nie ma — a poprawka bywa samym układem.
  late final String textLayout = _layout(_rawText);
  /// Chwyty z podziałem na wersy — które akordy stoją przy którym wersie.
  late final String chordsLayout = _layout(_rawChords);

  /// Czy obie piosenki mają identyczny surowy tekst (pozwala pominąć [textLayout] i `alignLines`).
  bool hasSameRawText(SongSimilarityProfile other) => _rawText == other._rawText;

  /// Czy obie piosenki mają identyczne surowe chwyty (pozwala pominąć [chordsLayout]).
  bool hasSameRawChords(SongSimilarityProfile other) => _rawChords == other._rawChords;

  /// Bez tego, czego nie widać: `\r`, spacji na końcu wersu, ciągów spacji
  /// w środku i pustych linii na brzegach. Wcięcie na początku wersu zostaje.
  static String _layout(String raw) {
    final StringBuffer buf = StringBuffer();
    final int len = raw.length;
    int lineStart = 0;
    int pendingNewlines = 0;
    bool hasOutput = false;

    while (lineStart <= len) {
      int lineEnd = raw.indexOf('\n', lineStart);
      if (lineEnd < 0) lineEnd = len;

      // Przytnij białe znaki z prawej strony linii (w tym `\r`).
      int end = lineEnd;
      while (end > lineStart && isWhitespace(raw.codeUnitAt(end - 1))) {
        end--;
      }

      if (end == lineStart) {
        if (hasOutput) pendingNewlines++;
      } else {
        for (int k = 0; k < pendingNewlines; k++) {
          buf.writeCharCode(0x0a);
        }
        pendingNewlines = 1;
        hasOutput = true;

        // Zachowaj wcięcie z początku linii (bez `\r`).
        int i = lineStart;
        while (i < end) {
          final int c = raw.codeUnitAt(i);
          if (!isWhitespace(c)) break;
          if (c != 0x0d) buf.writeCharCode(c);
          i++;
        }

        // Zbij ciągi białych znaków między niebiałymi znakami do jednej spacji.
        bool inSpace = false;
        while (i < end) {
          final int c = raw.codeUnitAt(i++);
          if (c == 0x0d) continue;
          if (isWhitespace(c)) {
            inSpace = true;
          } else {
            if (inSpace) {
              buf.writeCharCode(0x20);
              inSpace = false;
            }
            buf.writeCharCode(c);
          }
        }
      }

      if (lineEnd == len) break;
      lineStart = lineEnd + 1;
    }

    return buf.toString();
  }

  /// Wersy bez powtórzeń — refren liczy się raz, gdziekolwiek stoi.
  late final List<ProfileLine> lines = [for (final l in {..._ordered}) ProfileLine(l)];

  /// Indeks trigramów wersów tej piosenki — do szybkiego `alignLines`.
  late final LineTrigramIndex lineTrigrams = LineTrigramIndex.of(lines);

  /// Ile tekstu ma piosenka: suma wag wersów.
  late final double totalWeight = lines.fold(0.0, (a, l) => a + l.weight);

  /// Pary sąsiednich wersów z tekstu, bez powtórzeń.
  late final List<LineWindow> windows = () {
    final Map<String, int> index = <String, int>{
      for (int i = 0; i < lines.length; i++) lines[i].text: i,
    };
    final Set<int> seen = <int>{};
    final List<LineWindow> out = <LineWindow>[];
    for (int i = 0; i + 1 < _ordered.length; i++) {
      final int first = index[_ordered[i]]!;
      final int second = index[_ordered[i + 1]]!;
      if (seen.add(first * lines.length + second)) {
        out.add(LineWindow.fromLines(lines[first], lines[second], first, second));
      }
    }
    return out;
  }();

  /// Sylaby w kolejnych wersach — przeróbka trzyma metrum oryginału.
  late final List<int> meter = [for (final l in _ordered) _syllables(l)];

  /// Pary sąsiednich akordów — patrz [chordPairs].
  late final Set<int> chordPairsSet = chordPairs(_rawChords);

  bool get hasChords => chordPairsSet.isNotEmpty;

  /// Tytuł główny jednej piosenki jest tytułem (głównym albo ukrytym)
  /// drugiej. Sam wspólny tytuł ukryty to za mało: ukryte bywają tagami
  /// („Kasia Sienkiewicz” na czterech różnych piosenkach).
  bool sharesTitleWith(SongSimilarityProfile o) =>
      (titleKey.isNotEmpty && o.titleKeys.contains(titleKey)) ||
      (o.titleKey.isNotEmpty && titleKeys.contains(o.titleKey));
}

/// Dopasowanie wersów dwóch piosenek: dla każdego wersu najbliższy wers
/// drugiej, w obie strony. Kolejność zwrotek, powtórzenia refrenu
/// i literówki nie mają znaczenia; dopisane i ucięte zwrotki widać po
/// asymetrii.
library;

import 'dart:typed_data';

import 'profile.dart';

/// Od tego podobieństwa (Dice na trigramach znaków) dwa wersy to „ten sam
/// wers”. Literówka psuje 2–3 trigramy, nie całe słowo, więc wers
/// z literówką zostaje tym samym wersem, a przeróbka („kilka słów inaczej”)
/// już nie.
const double kLineMatch = 0.7;

/// Poniżej tego wers nie ma w drugiej piosence nawet połówki siebie — nie ma
/// sensu szukać go w oknach.
const double _windowFrom = 0.4;

/// Okna sprawdzamy też dla wersów dopasowanych słabo: sklejony wers
/// „a1 a2” potrafi przekroczyć [kLineMatch] z samą dłuższą połówką, a wtedy
/// krótsza zostaje bez pary.
const double _windowBelow = 0.9;

double _dice(List<int> a, List<int> b) {
  if (a.isEmpty || b.isEmpty) return 0;
  var i = 0, j = 0, shared = 0;
  while (i < a.length && j < b.length) {
    final x = a[i], y = b[j];
    if (x == y) {
      shared++;
      i++;
      j++;
    } else if (x < y) {
      i++;
    } else {
      j++;
    }
  }
  return 2 * shared / (a.length + b.length);
}

/// Współdzielony bufor zliczeń wspólnych trigramów w [alignLines] — unika
/// alokacji macierzy na każde porównanie.
Int32List _alignCounts = Int32List(0);

Int32List _countsBuffer(int size) {
  if (_alignCounts.length < size) {
    _alignCounts = Int32List(size);
  } else {
    _alignCounts.fillRange(0, size, 0);
  }
  return _alignCounts;
}

/// Najlepsze podobieństwo każdego wersu [a] do wersu [b] i odwrotnie.
({List<double> a, List<double> b}) alignLines(SongSimilarityProfile a, SongSimilarityProfile b) {
  final List<ProfileLine> la = a.lines, lb = b.lines;
  final int na = la.length, nb = lb.length;
  // Ten sam surowy tekst daje te same niepuste wersy — każdy ma Dice = 1.0,
  // a okna i tak nic nie poprawią (>= _windowBelow).
  if (a.hasSameRawText(b)) {
    return (
      a: List<double>.filled(na, 1.0),
      b: List<double>.filled(nb, 1.0),
    );
  }

  final LineTrigramIndex ia = a.lineTrigrams;
  final LineTrigramIndex ib = b.lineTrigrams;
  final List<int> ta = ia.trigrams, tb = ib.trigrams;
  final Int32List oa = ia.offsets, ob = ib.offsets;
  final Int32List pa = ia.lineIds, pb = ib.lineIds;
  final Int32List counts = _countsBuffer(na * nb);

  // Jedno scalenie posortowanych trigramów piosenek zamiast O(na·nb·L)
  // osobnych przecięć par wersów.
  int ka = 0, kb = 0;
  final int lenTa = ta.length, lenTb = tb.length;
  while (ka < lenTa && kb < lenTb) {
    final int va = ta[ka], vb = tb[kb];
    if (va == vb) {
      final int aStart = oa[ka], aEnd = oa[ka + 1];
      final int bStart = ob[kb], bEnd = ob[kb + 1];
      for (int x = aStart; x < aEnd; x++) {
        final int row = pa[x] * nb;
        for (int y = bStart; y < bEnd; y++) {
          counts[row + pb[y]]++;
        }
      }
      ka++;
      kb++;
    } else if (va < vb) {
      ka++;
    } else {
      kb++;
    }
  }

  final Int32List lenAs = ia.lineLengths, lenBs = ib.lineLengths;
  final Float64List bestA = Float64List(na);
  final Float64List bestB = Float64List(nb);
  for (int i = 0; i < na; i++) {
    final int lenA = lenAs[i];
    final int row = i * nb;
    double ba = 0.0;
    for (int j = 0; j < nb; j++) {
      final int shared = counts[row + j];
      if (shared == 0) continue;
      final double s = (2 * shared) / (lenA + lenBs[j]);
      if (s > ba) ba = s;
      if (s > bestB[j]) bestB[j] = s;
    }
    bestA[i] = ba;
  }

  void windows(SongSimilarityProfile p, List<double> bestP, SongSimilarityProfile q, List<double> bestQ) {
    final List<ProfileLine> lp = p.lines;
    List<LineWindow>? qWindows;
    for (int i = 0; i < lp.length; i++) {
      if (bestP[i] < _windowFrom || bestP[i] >= _windowBelow) continue;
      qWindows ??= q.windows;
      final List<int> x = lp[i].trigrams;
      final int lx = x.length;
      for (final LineWindow w in qWindows) {
        final List<int> y = w.trigrams;
        final int ly = y.length;
        final double bound = 2 * (lx < ly ? lx : ly) / (lx + ly);
        if (bound <= bestP[i] &&
            (bound < kLineMatch || (bound <= bestQ[w.first] && bound <= bestQ[w.second]))) {
          continue;
        }
        final double s = _dice(x, y);
        if (s > bestP[i]) bestP[i] = s;
        // Wers pasuje do dwóch sklejonych — oba mają parę.
        if (s >= kLineMatch) {
          if (s > bestQ[w.first]) bestQ[w.first] = s;
          if (s > bestQ[w.second]) bestQ[w.second] = s;
        }
      }
    }
  }

  windows(a, bestA, b, bestB);
  windows(b, bestB, a, bestA);
  return (a: bestA, b: bestB);
}

/// Najdłuższy wspólny podciąg liczb sylab w wersach, przez długość
/// krótszej piosenki. Przeróbka trzyma metrum, choć zmienia słowa. Ucięte
/// do [_meterCap] wersów — dalej niczego to nie zmienia, a koszt rośnie
/// z kwadratem.
double meterSimilarity(List<int> a, List<int> b) {
  if (a.isEmpty || b.isEmpty) return 0;
  final int xLen = a.length > _meterCap ? _meterCap : a.length;
  final int yLen = b.length > _meterCap ? _meterCap : b.length;
  if (xLen == yLen) {
    bool same = true;
    for (int i = 0; i < xLen; i++) {
      if (a[i] != b[i]) {
        same = false;
        break;
      }
    }
    if (same) return 1.0;
  }
  final Int32List dp = Int32List(yLen + 1);
  for (int i = 1; i <= xLen; i++) {
    final int xi = a[i - 1];
    int prevDiag = 0;
    for (int j = 1; j <= yLen; j++) {
      final int up = dp[j];
      final int val = xi == b[j - 1]
          ? prevDiag + 1
          : (up > dp[j - 1] ? up : dp[j - 1]);
      prevDiag = up;
      dp[j] = val;
    }
  }
  return dp[yLen] / (xLen < yLen ? xLen : yLen);
}

const _meterCap = 150;

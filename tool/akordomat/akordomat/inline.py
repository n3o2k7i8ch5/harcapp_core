"""Chords attached to syllables: where in the line each chord change happens.

Result per line: [(char offset, Chord)], rendered as ChordPro-style inline text
("A [e]droga wiedzie w [D]przód").
"""
from __future__ import annotations

import re

from .chords import Chord, Segment

_VOW = set('aąeęioóuyAĄEĘIOÓUY')
_DIGRAPHS = ('ch', 'cz', 'sz', 'rz', 'dz', 'dź', 'dż')


def syllable_starts(word: str) -> list[int]:
    """Approximate Polish syllabification: offsets (within word) where syllables start."""
    w = word.lower()
    nuclei = []
    i = 0
    while i < len(w):
        if w[i] in _VOW and not (w[i] == 'i' and i + 1 < len(w) and w[i + 1] in _VOW):
            j = i
            while j + 1 < len(w) and w[j + 1] in _VOW:
                j += 1
            nuclei.append((i, j))
            i = j + 1
        else:
            i += 1
    if len(nuclei) <= 1:
        return [0]
    starts = [0]
    for (a0, a1), (b0, b1) in zip(nuclei, nuclei[1:]):
        cons_start = a1 + 1
        onset = b0
        # 'i' softening before the vowel belongs to the onset (się, nie)
        if onset > 0 and w[onset - 1] == 'i' and onset - 1 >= cons_start:
            onset -= 1
        # keep one consonant (or digraph) as the next syllable's onset
        if onset - cons_start >= 2:
            cut = onset - 1
            if w[onset - 2:onset] in _DIGRAPHS:
                cut = onset - 2
            if onset - 3 >= cons_start and w[onset - 3:onset - 1] in _DIGRAPHS:
                cut = min(cut, onset - 3) if w[onset - 1] in 'rlłwj' else cut
        else:
            cut = cons_start
        starts.append(max(cut, starts[-1] + 1))
    # skip leading punctuation
    m = re.match(r'[^\wąćęłńóśźżĄĆĘŁŃÓŚŹŻ]*', word)
    if m and m.end() and starts[0] == 0:
        starts[0] = min(m.end(), len(word) - 1)
    return starts


def syllables_with_times(words) -> list[tuple[int, float | None]]:
    """words: [(offset, token, start, end)] -> [(char offset in line, start time | None)]."""
    out = []
    # interpolate missing word times from neighbours
    times = [(s, e) for _, _, s, e in words]
    for k, (s, e) in enumerate(times):
        if s is None:
            prev = next((times[j][1] for j in range(k - 1, -1, -1) if times[j][1] is not None), None)
            nxt = next((times[j][0] for j in range(k + 1, len(times)) if times[j][0] is not None), None)
            if prev is not None and nxt is not None:
                times[k] = (prev, nxt)
            elif prev is not None:
                times[k] = (prev, prev + 0.4)
            elif nxt is not None:
                times[k] = (max(0.0, nxt - 0.4), nxt)
    for (off, tok, _, _), (s, e) in zip(words, times):
        st = syllable_starts(tok)
        for i, so in enumerate(st):
            t = None if s is None else s + (e - s) * i / len(st)
            out.append((off + so, t))
    return out


def place_line(chords: list[Chord], words, segs: list[Segment], t_line: float | None, t_end: float | None,
               line: str) -> list[tuple[int, Chord]]:
    if not chords:
        return []
    syl = syllables_with_times(words or [])
    if not syl or t_line is None:
        # no timing: spread evenly over the line
        n = len(chords)
        return [(int(len(line) * i / n), c) for i, c in enumerate(chords)]
    t_end = t_end if t_end is not None else t_line + 4
    times: list[float | None] = []
    cursor = t_line - 1.0
    for c in chords:
        found = None
        for s in segs:
            if s.end <= cursor or s.start > t_end:
                continue
            if s.chord.triad() == c.triad():
                found = max(s.start, t_line)
                cursor = max(s.start, cursor) + 0.05
                break
        times.append(found)
    pos: list[int] = []
    for i, t in enumerate(times):
        if i == 0 and (t is None or t <= t_line + 0.3):
            p = 0
        elif t is None:
            p = None
        else:
            # first syllable starting at or after t (minus tolerance), else the last one
            cand = [o for o, st in syl if st is not None and st >= t - 0.25]
            p = cand[0] if cand else syl[-1][0]
        pos.append(p)
    # fill unknowns and enforce increasing positions on syllable starts
    offs = [o for o, _ in syl]
    res = []
    last = -1
    for i, (p, c) in enumerate(zip(pos, chords)):
        if p is None:
            remaining = len(chords) - i
            later = [o for o in offs if o > last]
            p = later[max(0, len(later) // (remaining + 1))] if later else len(line)
        if p <= last:
            later = [o for o in offs if o > last]
            p = later[0] if later else len(line)
        res.append((p, c))
        last = p
    return res


def render_inline(line: str, placed: list[tuple[int, Chord]]) -> str:
    out, prev = [], 0
    for p, c in placed:
        p = min(p, len(line))
        out.append(line[prev:p])
        if p == len(line) and not line.endswith(' '):
            out.append(' ')
        out.append(f'[{c.name()}]')
        prev = p
    out.append(line[prev:])
    return ''.join(out)

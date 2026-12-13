"""Chord decoding (frame probabilities -> segments) and Polish songbook notation."""
from __future__ import annotations

import re
from dataclasses import dataclass

import numpy as np

from .chordrec import FRAME, QUALITIES

ROOTS_PL = ['C', 'Cis', 'D', 'Dis', 'E', 'F', 'Fis', 'G', 'Gis', 'A', 'B', 'H']
FAMILY = {  # ChordMini quality -> (family, extension in songbook notation)
    'maj': ('maj', ''), 'maj6': ('maj', '6'), 'maj7': ('maj', '7+'), '7': ('maj', '7'),
    'aug': ('maj', ''), 'sus2': ('maj', '2'), 'sus4': ('maj', '4'),
    'min': ('min', ''), 'min6': ('min', '6'), 'min7': ('min', '7'), 'minmaj7': ('min', ''),
    'dim': ('dim', '0'), 'dim7': ('dim', '0'), 'hdim7': ('dim', '0'),
}
FAMILIES = ['maj', 'min', 'dim']


@dataclass(frozen=True)
class Chord:
    root: int          # 0..11, -1 = no chord
    family: str        # maj | min | dim | N
    ext: str = ''      # '', '7', '7+', '6', '4', '2', '0'

    @property
    def is_none(self):
        return self.root < 0

    def name(self) -> str:
        if self.is_none:
            return 'N'
        r = ROOTS_PL[self.root]
        if self.family == 'maj':
            return r + self.ext
        if self.family == 'min':
            return r.lower() + self.ext
        return r + '0'

    def transpose(self, t: int) -> 'Chord':
        return self if self.is_none else Chord((self.root + t) % 12, self.family, self.ext)

    def triad(self) -> 'Chord':
        return Chord(self.root, self.family, '')


@dataclass
class Segment:
    start: float
    end: float
    chord: Chord
    conf: float

    @property
    def dur(self):
        return self.end - self.start


_PL_ROOT = {n.lower(): i for i, n in enumerate(ROOTS_PL)}
_PL_ROOT.update({'es': 3, 'as': 8, 'des': 1, 'ges': 6, 'ais': 10, 'his': 0, 'eis': 5, 'fes': 4, 'ces': 11, 'hes': 10})


def parse_pl(name: str) -> Chord | None:
    """Parses songbook notation (a, H7, Fis, cis7, F7+, Hsus4, Am, Dm ...)."""
    m = re.fullmatch(r'([A-Ha-h](?:is|es|s)?)(m(?!aj))?(.*)', name.strip())
    if not m:
        return None
    root_s, m_suffix, rest = m.groups()
    root = _PL_ROOT.get(root_s.lower())
    if root is None:
        return None
    minor = root_s[0].islower() or bool(m_suffix)
    rest = rest.replace('sus4', '4').replace('sus2', '2').replace('sus', '4')
    if rest.startswith('0') or rest.startswith('dim'):
        return Chord(root, 'dim', '0')
    ext = ''
    for e in ('7+', '7', '6', '4', '2', '9'):
        if rest.startswith(e):
            ext = '7' if e == '9' else e
            break
    return Chord(root, 'min' if minor else 'maj', ext)


def _family_probs(p: np.ndarray) -> np.ndarray:
    """(T,170) -> (T,37): 12 roots x {maj,min,dim} + N."""
    out = np.zeros((p.shape[0], 37), np.float32)
    for r in range(12):
        for qi, q in enumerate(QUALITIES):
            fam = FAMILIES.index(FAMILY[q][0])
            out[:, r * 3 + fam] += p[:, r * 14 + qi]
    out[:, 36] = p[:, 168] + p[:, 169]
    return out


def viterbi(logp: np.ndarray, switch_penalty: float) -> np.ndarray:
    T, S = logp.shape
    score = logp[0].copy()
    back = np.zeros((T, S), np.int32)
    for t in range(1, T):
        best = score.argmax()
        stay = score
        move = score[best] - switch_penalty
        choose_move = move > stay
        back[t] = np.where(choose_move, best, np.arange(S))
        score = np.where(choose_move, move, stay) + logp[t]
    path = np.empty(T, np.int32)
    path[-1] = score.argmax()
    for t in range(T - 1, 0, -1):
        path[t - 1] = back[t, path[t]]
    return path


# chords typical for a major key (relative to its tonic): (interval, family) -> weight
_KEY_CHORDS = {(0, 'maj'): 1.0, (2, 'min'): 1.0, (4, 'min'): 0.8, (5, 'maj'): 1.0, (7, 'maj'): 1.0, (9, 'min'): 1.0,
               (4, 'maj'): 0.8, (10, 'maj'): 0.7, (2, 'maj'): 0.7, (5, 'min'): 0.6, (9, 'maj'): 0.5, (11, 'dim'): 0.4,
               (8, 'maj'): 0.5, (3, 'maj'): 0.4, (7, 'min'): 0.4, (11, 'maj'): 0.5}


def key_prior(key_root: int, mode: str, floor: float = 0.2) -> np.ndarray:
    tonic = key_root if mode == 'maj' else (key_root + 3) % 12   # minor -> relative major
    w = np.full(37, floor, np.float32)
    for (iv, fam), v in _KEY_CHORDS.items():
        w[((tonic + iv) % 12) * 3 + FAMILIES.index(fam)] = max(v, floor)
    w[36] = 1.0
    return w


def decode(probs: np.ndarray, switch_penalty: float = 6.0, ext_threshold: float = 0.45,
           min_seg: float = 0.25, key_weight: float = 0.0) -> list[Segment]:
    fam = _family_probs(probs)
    logp = np.log(fam + 1e-6)
    if key_weight > 0:
        first = decode(probs, switch_penalty, ext_threshold, min_seg, 0.0)
        logp = logp + key_weight * np.log(key_prior(*estimate_key(first)))[None, :]
    path = viterbi(logp, switch_penalty)
    segs: list[Segment] = []
    s = 0
    for t in range(1, len(path) + 1):
        if t == len(path) or path[t] != path[s]:
            state = int(path[s])
            seg_p = probs[s:t].mean(0)
            if state == 36:
                ch = Chord(-1, 'N')
            else:
                r, fam_i = divmod(state, 3)
                family = FAMILIES[fam_i]
                # extension: dominant quality within this root+family if it is strong enough
                ext_mass = {}
                total = 0.0
                for qi, q in enumerate(QUALITIES):
                    f, e = FAMILY[q]
                    if f != family:
                        continue
                    v = seg_p[r * 14 + qi]
                    total += v
                    ext_mass[e] = ext_mass.get(e, 0.0) + v
                ext = ''
                if family == 'dim':
                    ext = '0'
                else:
                    best_e = max((e for e in ext_mass if e), key=lambda e: ext_mass[e], default='')
                    if best_e in ('7',) and total > 0 and ext_mass[best_e] / total >= ext_threshold:
                        ext = best_e
                ch = Chord(r, family, ext)
            conf = float(fam[s:t, path[s]].mean())
            segs.append(Segment(s * FRAME, t * FRAME, ch, conf))
            s = t
    # merge too-short segments into the neighbour
    merged: list[Segment] = []
    for sg in segs:
        if merged and (sg.dur < min_seg or merged[-1].chord == sg.chord):
            if merged[-1].chord == sg.chord or sg.dur < min_seg:
                merged[-1] = Segment(merged[-1].start, sg.end, merged[-1].chord, merged[-1].conf)
                continue
        merged.append(sg)
    return merged


# ---- key estimation / easy transposition ------------------------------------

_MAJ_PROFILE = np.array([6.35, 2.23, 3.48, 2.33, 4.38, 4.09, 2.52, 5.19, 2.39, 3.66, 2.29, 2.88])
_MIN_PROFILE = np.array([6.33, 2.68, 3.52, 5.38, 2.60, 3.53, 2.54, 4.75, 3.98, 2.69, 3.34, 3.17])


def estimate_key(segs: list[Segment]) -> tuple[int, str]:
    """Key from the duration-weighted chord tones (Krumhansl profiles)."""
    chroma = np.zeros(12)
    for s in segs:
        c = s.chord
        if c.is_none:
            continue
        third = 4 if c.family == 'maj' else 3
        fifth = 6 if c.family == 'dim' else 7
        for iv, w in ((0, 1.0), (third, 0.8), (fifth, 0.8)):
            chroma[(c.root + iv) % 12] += w * s.dur
    best = (-9e9, 0, 'maj')
    for r in range(12):
        for mode, prof in (('maj', _MAJ_PROFILE), ('min', _MIN_PROFILE)):
            v = np.corrcoef(chroma, np.roll(prof, r))[0, 1]
            if v > best[0]:
                best = (v, r, mode)
    return best[1], best[2]


def key_name(root: int, mode: str) -> str:
    return ROOTS_PL[root] + '-dur' if mode == 'maj' else ROOTS_PL[root].lower() + '-moll'


# Open-position friendly chords (guitar). Everything else costs a barre.
_EASY = {'C', 'D', 'E', 'G', 'A', 'a', 'd', 'e', 'E7', 'A7', 'D7', 'G7', 'C7', 'H7', 'a7', 'e7', 'd7',
         'F', 'h', 'C7+', 'F7+', 'D2', 'D4', 'A4', 'A2', 'E4', 'a6', 'G6', 'D6'}
_MEDIUM = {'F', 'h', 'H7', 'fis', 'B', 'H', 'g', 'c', 'Fis7', 'h7', 'fis7', 'F7'}


def chord_cost(c: Chord) -> float:
    n = c.name()
    if c.is_none:
        return 0.0
    if n in ('F', 'h', 'H7'):
        return 0.5
    if n in _EASY:
        return 0.0
    if n in _MEDIUM:
        return 1.0
    return 2.0


def easiest_transposition(chords: list[Chord], min_gain: float = 0.25) -> int:
    """Transposition (semitones, -6..5) making the chords easier on guitar. The recording key is kept
    unless the average difficulty per chord drops by at least `min_gain`; t < 0 = capo on fret -t."""
    if not chords:
        return 0
    def cost(t):
        return sum(chord_cost(c.transpose(t)) for c in chords) / len(chords) + 0.03 * abs(t)
    best_t = min(range(-6, 6), key=cost)
    return best_t if cost(0) - cost(best_t) >= min_gain else 0


def viterbi_T(logp: np.ndarray, trans: np.ndarray) -> np.ndarray:
    T, S = logp.shape
    score = logp[0].copy()
    back = np.zeros((T, S), np.int32)
    for t in range(1, T):
        cand = score[:, None] + trans
        back[t] = cand.argmax(0)
        score = cand[back[t], np.arange(S)] + logp[t]
    path = np.empty(T, np.int32)
    path[-1] = score.argmax()
    for t in range(T - 1, 0, -1):
        path[t - 1] = back[t, path[t]]
    return path


def decode_beats(probs: np.ndarray, beats: np.ndarray, switch_penalty: float = 2.0, ext_threshold: float = 1.1,
                 key_weight: float = 0.0, subdiv: int = 1, lm=None, lm_weight: float = 0.0,
                 extra: np.ndarray | None = None) -> list[Segment]:
    """Beat-synchronous decoding: one chord per beat (or beat subdivision), Viterbi over beats."""
    if len(beats) < 4:
        return decode(probs, key_weight=key_weight)
    b = np.asarray(beats, float)
    if subdiv > 1:
        b = np.concatenate([np.linspace(b[i], b[i + 1], subdiv, endpoint=False) for i in range(len(b) - 1)] + [b[-1:]])
    T = probs.shape[0]
    edges = np.concatenate([[0.0], b, [T * FRAME]])
    fr = np.clip((edges / FRAME).round().astype(int), 0, T)
    keep = [i for i in range(len(fr) - 1) if fr[i + 1] > fr[i]]
    spans = [(fr[i], fr[i + 1]) for i in keep]
    times = [(edges[i], edges[i + 1]) for i in keep]
    fam = _family_probs(probs)
    agg = np.stack([fam[a:z].mean(0) for a, z in spans])
    full = np.stack([probs[a:z].mean(0) for a, z in spans])
    logp = np.log(agg + 1e-6)
    if extra is not None:  # additional frame-level log-evidence (T x 37), e.g. bass root
        n = min(len(extra), T)
        logp = logp + np.stack([extra[min(a, n - 1):max(min(z, n), min(a, n - 1) + 1)].mean(0) for a, z in spans])
    key = estimate_key(decode(probs)) if (key_weight > 0 or lm is not None) else None
    if key_weight > 0:
        logp = logp + key_weight * np.log(key_prior(*key))[None, :]
    if lm is not None and lm_weight > 0:
        from .chordlm import transitions
        path = viterbi_T(logp, transitions(lm, *key, switch_penalty, lm_weight))
    else:
        path = viterbi(logp, switch_penalty)
    segs: list[Segment] = []
    s = 0
    for t in range(1, len(path) + 1):
        if t == len(path) or path[t] != path[s]:
            state = int(path[s])
            w = np.array([z - a for a, z in spans[s:t]], float)
            seg_p = (full[s:t] * w[:, None]).sum(0) / w.sum()
            segs.append(Segment(times[s][0], times[t - 1][1], _state_chord(state, seg_p, ext_threshold),
                                float(agg[s:t, state].mean())))
            s = t
    return segs


def _state_chord(state: int, seg_p: np.ndarray, ext_threshold: float) -> Chord:
    if state == 36:
        return Chord(-1, 'N')
    r, fam_i = divmod(state, 3)
    family = FAMILIES[fam_i]
    if family == 'dim':
        return Chord(r, 'dim', '0')
    total, sev = 0.0, 0.0
    for qi, q in enumerate(QUALITIES):
        f, e = FAMILY[q]
        if f == family:
            total += seg_p[r * 14 + qi]
            if e == '7':
                sev += seg_p[r * 14 + qi]
    return Chord(r, family, '7' if total > 0 and sev / total >= ext_threshold else '')

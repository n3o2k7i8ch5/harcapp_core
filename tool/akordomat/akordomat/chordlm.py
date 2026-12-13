"""Chord bigram model learned from the songbook (all_songs.hrcpsng), in key-relative space.

States: 12 roots x {maj, min, dim} relative to the tonic of the major key (minor keys -> relative major).
Used as a transition prior in Viterbi decoding."""
from __future__ import annotations

import json
from pathlib import Path

import numpy as np

from .chords import FAMILIES, Chord, Segment, estimate_key, parse_pl

ROOT = Path(__file__).resolve().parents[1]
ALL_SONGS = ROOT.parents[1] / 'assets' / 'songs' / 'all_songs.hrcpsng'


def _state(c: Chord, tonic: int) -> int:
    return ((c.root - tonic) % 12) * 3 + FAMILIES.index(c.family)


def song_sequence(song: dict) -> list[Chord]:
    seq = []
    for p in song['parts']:
        src = song['refren'] if 'refren' in p else p
        if not src:
            continue
        for line in src.get('chords', '').split('\n'):
            for x in line.split():
                c = parse_pl(x)
                if c and (not seq or seq[-1].triad() != c.triad()):
                    seq.append(c.triad())
    return seq


def tonic_of(seq: list[Chord]) -> int:
    root, mode = estimate_key([Segment(0, 1, c, 1) for c in seq])
    return root if mode == 'maj' else (root + 3) % 12


def train(exclude: set[str] = frozenset(), alpha: float = 0.5) -> np.ndarray:
    songs = json.loads(ALL_SONGS.read_text())['official']
    counts = np.full((36, 36), alpha)
    for sid, v in songs.items():
        if sid in exclude:
            continue
        seq = song_sequence(v['song'])
        if len(seq) < 4:
            continue
        t = tonic_of(seq)
        st = [_state(c, t) for c in seq]
        for a, b in zip(st, st[1:]):
            counts[a, b] += 1
    np.fill_diagonal(counts, 0)
    return counts / counts.sum(1, keepdims=True)


def transitions(P_rel: np.ndarray, key_root: int, mode: str, switch: float, weight: float) -> np.ndarray:
    """37x37 log-transition matrix for the given key: staying = 0, switching = -switch + weight*log(36 P)."""
    tonic = key_root if mode == 'maj' else (key_root + 3) % 12
    idx = np.array([(((s // 3) - tonic) % 12) * 3 + s % 3 for s in range(36)])
    P = P_rel[np.ix_(idx, idx)]
    T = np.full((37, 37), -switch)
    T[:36, :36] += weight * np.log(np.maximum(P * 36, 1e-4))
    np.fill_diagonal(T, 0.0)
    return T

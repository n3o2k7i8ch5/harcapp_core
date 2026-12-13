"""Evaluation against chords from all_songs.hrcpsng.

  python -m akordomat.evaluate prepare --n 60          # download + analyse a sample (cached)
  python -m akordomat.evaluate score [--grid]          # compare with the songbook

Songbook keys often differ from the recording (easier guitar key, capo), so every
song is scored at its best transposition; transposition 0 means the songbook uses the
recording's key.
"""
from __future__ import annotations

import argparse
import dataclasses
import itertools
import json
import random
import sys
import traceback
from pathlib import Path

import numpy as np

from . import audio as A
from . import pipeline as P
from .chords import Chord, parse_pl

ALL_SONGS = Path(__file__).resolve().parents[3] / 'assets' / 'songs' / 'all_songs.hrcpsng'
SAMPLE = A.ROOT / 'eval_sample.json'


def load_songs():
    return json.loads(ALL_SONGS.read_text())['official']


def gt_chords(song: dict) -> list[list[Chord]]:
    out = []
    for p in song['parts']:
        src = song['refren'] if 'refren' in p else p
        for line in src['chords'].split('\n'):
            out.append([c for c in (parse_pl(x) for x in line.split()) if c is not None])
    return out


def pick_sample(n: int, seed: int = 7) -> list[str]:
    songs = load_songs()
    ids = sorted(k for k, v in songs.items() if v['song'].get('yt_video_id') and v['song']['parts'])
    random.Random(seed).shuffle(ids)
    return ids[:n]


def prepare(n: int, params: P.Params, sample_path: Path = SAMPLE, seed: int = 7, exclude=()):
    songs = load_songs()
    sample = json.loads(sample_path.read_text()) if sample_path.exists() else []
    ok = [s for s in sample if s in songs]
    for sid in pick_sample(n * 3, seed):
        if len(ok) >= n:
            break
        if sid in ok or sid in exclude:
            continue
        song = songs[sid]['song']
        try:
            P.run(song['yt_video_id'], P.parts_from_song(song), params, log=lambda *_: None)
            ok.append(sid)
            print(f'[{len(ok)}/{n}] {sid}', flush=True)
        except Exception as e:
            print(f'skip {sid}: {e}'.splitlines()[0][:200], flush=True)
        sample_path.write_text(json.dumps(ok, indent=1))


def _edit(a, b):
    d = list(range(len(b) + 1))
    for i in range(1, len(a) + 1):
        prev, d[0] = d[0], i
        for j in range(1, len(b) + 1):
            cur = d[j]
            d[j] = min(d[j] + 1, d[j - 1] + 1, prev + (a[i - 1] != b[j - 1]))
            prev = cur
    return d[-1]


def score_song(pred: list[list[Chord]], gt: list[list[Chord]], triads=True):
    """Returns (best transposition, metrics at that transposition)."""
    best = None
    for t in range(12):
        m = line_metrics(pred, gt, t, triads)
        if best is None or m['seq'] > best[1]['seq']:
            best = (t, m)
    t, m = best
    return (t if t <= 6 else t - 12), m


def line_metrics(pred, gt, t, triads):
    first = seq = exact = n = 0
    for p, g in zip(pred, gt):
        if not g:
            continue
        p = [(c.triad() if triads else c).transpose(t) for c in p]
        g = [(c.triad() if triads else c) for c in g]
        n += 1
        if p and p[0] == g[0]:
            first += 1
        seq += 1 - _edit(p, g) / max(len(p), len(g), 1)
        exact += p == g
    n = max(n, 1)
    return {'first': first / n, 'seq': seq / n, 'exact': exact / n}


def score(params: P.Params, ids=None, verbose=False, llm_model=None):
    songs = load_songs()
    ids = ids or json.loads(SAMPLE.read_text())
    rows = []
    for sid in ids:
        song = songs[sid]['song']
        res = P.run(song['yt_video_id'], P.parts_from_song(song), params, log=lambda *_: None)
        if llm_model:
            from .llm import refine
            refine(res, log=lambda *_: None, model=llm_model)
        pred = [cs for p in res['parts'] for cs in p.chords]
        gt = gt_chords(song)
        if sum(1 for g in gt if g) < 0.5 * len(gt):
            continue  # songbook entry without chords
        t, m = score_song(pred, gt)
        _, mf = score_song(pred, gt, triads=False)
        rows.append((sid, t, m, mf['exact'], res['matched']))
        if verbose:
            print(f"{sid[:50]:50} t={t:+d} first={m['first']:.2f} seq={m['seq']:.2f} exact={m['exact']:.2f} full={mf['exact']:.2f} lyr={res['matched']:.2f}")
    agg = {k: float(np.mean([r[2][k] for r in rows])) for k in ('first', 'seq', 'exact')}
    agg['exact_full'] = float(np.mean([r[3] for r in rows]))
    agg['same_key'] = float(np.mean([r[1] == 0 for r in rows]))
    return agg, rows


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument('cmd', choices=['prepare', 'score', 'tune', 'llm'])
    ap.add_argument('--models', default='haiku,sonnet')
    ap.add_argument('--limit', type=int, default=12)
    ap.add_argument('--n', type=int, default=40)
    ap.add_argument('-v', action='store_true')
    a = ap.parse_args(argv)
    if a.cmd == 'prepare':
        prepare(a.n, P.Params())
    elif a.cmd == 'score':
        agg, _ = score(P.Params(), verbose=True)
        print(json.dumps(agg, indent=1))
    elif a.cmd == 'llm':
        ids = json.loads(SAMPLE.read_text())[:a.limit]
        base, rows = score(P.Params(), ids)
        print('bez LLM', base, flush=True)
        for m in a.models.split(','):
            agg, rows2 = score(P.Params(), ids, llm_model=m)
            print(m, agg, flush=True)
            for r0, r1 in zip(rows, rows2):
                print(f"   {r0[0][:40]:40} seq {r0[2]['seq']:.2f} -> {r1[2]['seq']:.2f}  first {r0[2]['first']:.2f} -> {r1[2]['first']:.2f}")
    else:
        tune()


GRID = {
    'beat_sync': [False, True],
    'beat_switch': [0.5, 1.0, 2.0, 3.0, 5.0],
    'subdiv': [1, 2],
    'chord_source': ['mix', 'accomp'],
    'switch_penalty': [3.0, 5.0, 8.0, 12.0],
    'shift': [0.0, 0.25, 0.5, 0.75, 1.0],
    'carry_max': [0.0, 0.5, 1.0, 1.5, 2.0],
    'head_skip': [0.0, 0.35],
    'min_dur': [0.2, 0.4, 0.6, 0.8],
    'post': [0.4, 0.8, 1.2, 2.0],
    'ext_threshold': [0.3, 0.45, 0.6, 1.1],
    'consistency': [False, True],
    'key_weight': [0.0, 0.3, 0.6, 1.0],
}


def tune(rounds=2, metric='seq'):
    """Coordinate descent over GRID (songs with a poor lyrics match are skipped)."""
    best = P.Params()
    ids = None
    best_agg, rows = score(best)
    ids = [r[0] for r in rows if r[4] >= 0.5]
    best_agg, _ = score(best, ids)
    print(f'{len(ids)} songs; start {best_agg}', flush=True)
    for _ in range(rounds):
        for k, vals in GRID.items():
            for v in vals:
                if getattr(best, k) == v:
                    continue
                p = dataclasses.replace(best, **{k: v})
                agg, _ = score(p, ids)
                if agg[metric] > best_agg[metric] + 1e-4:
                    best, best_agg = p, agg
                    print(f'  {k}={v} -> {metric}={agg[metric]:.3f} first={agg["first"]:.3f} exact={agg["exact"]:.3f}', flush=True)
    print('BEST', best, best_agg)


if __name__ == '__main__':
    main()

"""Ablations behind EXPERIMENTS.md. Each variant is a set of pipeline.Params overrides scored on
experiments/eval_ids.json (36 songs from all_songs.hrcpsng with a good lyrics match).

  PYTHONPATH=. .venv/bin/python experiments/ablations.py              # list variants
  PYTHONPATH=. .venv/bin/python experiments/ablations.py tta synth     # run some
  PYTHONPATH=. .venv/bin/python experiments/ablations.py all

Needs the cache from `python -m akordomat.evaluate prepare`. Some variants need extra assets:
bass/synth -> 4-stem Demucs (made on demand), roformer -> `audio-separator` on PATH.
"""
from __future__ import annotations

import dataclasses
import json
import sys
from pathlib import Path

from akordomat import evaluate as E
from akordomat import pipeline as P

IDS = json.loads((Path(__file__).parent / 'eval_ids.json').read_text())
V1 = dict(mms=False, rep_avg=False, shift=0.5, beat_sync=False, separator='htdemucs')   # first released version
H = dict(separator='htdemucs')   # most ablations were measured before RoFormer became the default

VARIANTS = {
    # --- kept (current defaults) --------------------------------------------------------------------
    'current': {},
    'v1': V1,
    'v1+beat_sync': {**V1, 'beat_sync': True},
    'v1+mms': {**V1, 'mms': True, 'shift': 0.25},
    'v1+rep_avg': {**V1, 'rep_avg': True},
    # --- rejected -----------------------------------------------------------------------------------
    'tta1': {**H, 'tta': 1},                                   # pitch-shift TTA ±1 semitone (CQT roll)
    'tta2': {**H, 'tta': 2},
    'accomp': {**H, 'chord_source': 'accomp'},                 # chords from the Demucs no_vocals stem
    'mix+accomp': {**H, 'chord_source': 'mix+accomp'},
    'tuning': {**H, 'tuning': True},                           # CQT tuning correction
    'btc_only': {**H, 'models': 'btc'},
    '2e1d_only': {**H, 'models': '2e1d'},
    'chord_lm': {**H, 'lm_weight': 1.0, 'lm_exclude': tuple(json.loads(E.SAMPLE.read_text()))},
    'bass': {**H, 'bass_weight': 0.6},                         # bass-stem root evidence
    'synth': {**H, 'synth_weight': 3.0},                       # analysis by synthesis (Karplus-Strong strums)
    'synth_tiebreak': {**H, 'synth_weight': 3.0, 'synth_margin': 0.2},
    'htdemucs': H,
    'roformer': {'separator': 'roformer'},                # Mel-Band RoFormer vocals for Whisper/MMS
    'roformer_accomp': {'separator': 'roformer', 'chord_source': 'accomp'},
}


def run(name: str):
    a, rows = E.score(dataclasses.replace(P.Params(), **VARIANTS[name]), IDS)
    lyr = sum(r[4] for r in rows) / len(rows)
    print(f"{name:16} first={a['first']:.3f} seq={a['seq']:.3f} exact={a['exact']:.3f} "
          f"full={a['exact_full']:.3f} lyrics_match={lyr:.3f}", flush=True)


if __name__ == '__main__':
    names = sys.argv[1:]
    if not names:
        print('\n'.join(VARIANTS))
    for n in (VARIANTS if names == ['all'] else names):
        run(n)

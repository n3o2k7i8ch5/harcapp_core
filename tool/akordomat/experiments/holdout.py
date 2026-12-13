"""Held-out check: songs never used for tuning (different random seed, tuning sample excluded).

  PYTHONPATH=. .venv/bin/python experiments/holdout.py prepare 30
  PYTHONPATH=. .venv/bin/python experiments/holdout.py score [--llm]
"""
from __future__ import annotations

import dataclasses
import json
import sys
from pathlib import Path

from akordomat import evaluate as E
from akordomat import pipeline as P

HOLDOUT = Path(__file__).parent / 'holdout_ids.json'
TUNING = set(json.loads(E.SAMPLE.read_text()))
V1 = dict(mms=False, rep_avg=False, shift=0.5, beat_sync=False, separator='htdemucs')


def show(name, a, rows):
    print(f"{name:22} first={a['first']:.3f} seq={a['seq']:.3f} exact={a['exact']:.3f} full={a['exact_full']:.3f} "
          f"same_key={a['same_key']:.2f} n={len(rows)}", flush=True)


if __name__ == '__main__':
    if sys.argv[1] == 'prepare':
        E.prepare(int(sys.argv[2]), P.Params(), HOLDOUT, seed=1234, exclude=TUNING)
    else:
        ids = json.loads(HOLDOUT.read_text())
        assert not TUNING & set(ids)
        _, rows = E.score(P.Params(), ids)
        good = [r[0] for r in rows if r[4] >= 0.5]
        print(f'{len(ids)} piosenek, {len(good)} z dopasowanym tekstem (>=50%)')
        for name, kw in (('v1 (pierwsza wersja)', V1), ('obecna', {})):
            a, r = E.score(dataclasses.replace(P.Params(), **kw), good)
            show(name, a, r)
        if '--llm' in sys.argv:
            a, r = E.score(P.Params(), good, llm_model='haiku')
            show('obecna + haiku', a, r)
        a, r = E.score(P.Params(), ids)
        show('obecna, wszystkie', a, r)

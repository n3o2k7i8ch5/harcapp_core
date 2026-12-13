"""Error decomposition of the current pipeline against the songbook.

For every songbook chord of a line: is it in our line output, sounding near the line but lost
(window/convention), too short, or never recognised near the line — and for the last group,
what the recogniser heard instead (relative major/minor, fourth/fifth neighbour, ...).
Also: songs where most chords are missing (likely a different version in the songbook).

  PYTHONPATH=. .venv/bin/python experiments/diagnose.py
"""
from __future__ import annotations

import collections
import json
from pathlib import Path

from akordomat import evaluate as E
from akordomat import pipeline as P

IDS = json.loads((Path(__file__).parent / 'eval_ids.json').read_text())


def main():
    songs = E.load_songs()
    cat, rel, per_song, tot = collections.Counter(), collections.Counter(), collections.Counter(), collections.Counter()
    for sid in IDS:
        s = songs[sid]['song']
        r = P.run(s['yt_video_id'], P.parts_from_song(s), log=lambda *_: None)
        gt = E.gt_chords(s)
        pred = [cs for p in r['parts'] for cs in p.chords]
        t, _ = E.score_song(pred, gt)
        t %= 12
        for k, g in enumerate(gt):
            t0, t1 = r['windows'][k]
            if not g or t0 is None or t1 is None:
                continue
            pl = [x.triad() for x in pred[k]]
            near = [sg for sg in r['segments'] if sg.end > t0 - 1 and sg.start < t1 + 1]
            for ch in g:
                ch = ch.triad().transpose(-t)
                tot[sid] += 1
                durs = [min(sg.end, t1 + 1) - max(sg.start, t0 - 1) for sg in near if sg.chord.triad() == ch]
                if ch in pl:
                    cat['in line output'] += 1
                elif durs and max(durs) >= 0.6:
                    cat['heard, assigned to another line'] += 1
                elif durs:
                    cat['heard, too short'] += 1
                else:
                    cat['never heard near the line'] += 1
                    per_song[sid] += 1
                    d, c = max(((min(sg.end, t1) - max(sg.start, t0), sg.chord.triad()) for sg in near),
                               key=lambda x: x[0], default=(0, None))
                    if c is None or c.is_none:
                        rel['no chord / N'] += 1
                        continue
                    iv = (c.root - ch.root) % 12
                    if c.family != ch.family and ((ch.family == 'maj' and iv == 9) or (ch.family == 'min' and iv == 3)):
                        rel['relative major/minor (C<->a)'] += 1
                    elif c.family != ch.family and ((ch.family == 'maj' and iv == 4) or (ch.family == 'min' and iv == 8)):
                        rel['mediant (C<->e)'] += 1
                    elif iv == 0:
                        rel['same root, other quality'] += 1
                    elif iv in (5, 7):
                        rel['fourth/fifth neighbour'] += 1
                    else:
                        rel['other'] += 1
    n = sum(cat.values())
    print('songbook chords:', n)
    for k, v in cat.most_common():
        print(f'  {k:34} {v / n:.2f}')
    m = sum(rel.values())
    print('never heard -> what was heard instead:')
    for k, v in rel.most_common():
        print(f'  {k:34} {v / m:.2f}')
    print('songs with most chords never heard (likely another version in the songbook):')
    for sid, v in sorted(per_song.items(), key=lambda x: -x[1] / tot[x[0]])[:8]:
        print(f'  {sid[:50]:50} {v / tot[sid]:.2f}')


if __name__ == '__main__':
    main()

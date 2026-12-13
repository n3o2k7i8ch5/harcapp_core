"""Side-by-side songbook vs tool output for one song, line by line ('!!' = differs).

  PYTHONPATH=. .venv/bin/python experiments/compare_song.py 'o!_marcin_luter@jacek_kaczmarski' [param=value ...]
"""
import sys,dataclasses
from akordomat import pipeline as P, evaluate as E
songs=E.load_songs(); sid=sys.argv[1]; s=songs[sid]['song']
kw=dict(a.split('=') for a in sys.argv[2:])
import dataclasses as _d
fields={f.name: f.type for f in _d.fields(P.Params)}
kw={k:(v=='1' if fields[k] in ('bool',bool) else (v if fields[k] in ('str',str) else (int(v) if fields[k] in ('int',int) else float(v)))) for k,v in kw.items()}
r=P.run(s['yt_video_id'],P.parts_from_song(s),P.Params(**kw),log=lambda *_:None)
pred=[cs for p in r['parts'] for cs in p.chords]; gt=E.gt_chords(s)
t,m=E.score_song(pred,gt); print(t,m)
k=0
for (pi,li,line),tm,ev in zip(P.flat_lines(r['parts']),r['timings'],r['evidence']):
    g=' '.join(c.name() for c in gt[k]); p=' '.join(c.transpose(t%12).name() for c in pred[k])
    e=' '.join(f"{n}" for n,d in ev)
    print(f"{'  ' if g.split()==p.split() else '!!'} {line[:34]:34} | {g:14} | {p:14} | {tm.start or 0:6.1f}");k+=1

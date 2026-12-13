"""akordomat — chords for a song from its YouTube recording.

  akordomat <link YT | id | plik audio> [--text tekst.txt | --song <id z all_songs>]
            [--transpose easy|orig|<półtony>] [--inline] [--llm] [--out wynik.hrcpsng]

Tekst (--text): części oddzielone pustą linią; refren zaczyna się linią „Ref:”,
a samotne „Ref:” dalej powtarza refren. Bez tekstu — tekst z transkrypcji (Whisper).
"""
from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

from . import pipeline as P
from .chords import easiest_transposition, key_name


def main(argv=None):
    ap = argparse.ArgumentParser(prog='akordomat', description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('source', help='link/id YouTube albo ścieżka do pliku audio')
    g = ap.add_mutually_exclusive_group()
    g.add_argument('--text', help='plik z tekstem piosenki')
    g.add_argument('--song', help='id piosenki z all_songs.hrcpsng (tekst stamtąd)')
    ap.add_argument('--transpose', default='easy',
                    help='easy = łatwa tonacja na gitarę + kapodaster (domyślnie), orig = tonacja nagrania, liczba = półtony')
    ap.add_argument('--llm', action='store_true',
                    help='dopracuj chwyty modelem językowym (claude CLI); na piosenkach testowych zysk ~1 pkt')
    ap.add_argument('--llm-model', default='haiku', help='model do dopracowania (domyślnie haiku; w testach sonnet nie był lepszy)')
    ap.add_argument('--inline', action='store_true', help='pokaż chwyty przy sylabach (ChordPro: „A [e]droga wiedzie”)')
    ap.add_argument('--separator', default='roformer', choices=['roformer', 'htdemucs'],
                    help='oddzielanie wokalu: roformer (domyślnie, dokładniejszy) albo htdemucs')
    ap.add_argument('--lang', default='pl')
    ap.add_argument('--out', help='zapisz wynik jako .hrcpsng (JSON)')
    a = ap.parse_args(argv)

    parts = None
    song_meta = {}
    if a.text:
        parts = P.parts_from_text(Path(a.text).read_text())
    elif a.song:
        from .evaluate import load_songs
        entry = load_songs()[a.song]['song']
        parts = P.parts_from_song(entry)
        song_meta = {k: entry.get(k) for k in ('title', 'text_authors', 'composers', 'performers')}

    log = lambda *x: print(*x, file=sys.stderr)
    res = P.run(a.source, parts, P.Params(separator=a.separator), language=a.lang, log=log)
    parts = res['parts']
    if a.llm:
        from .llm import refine
        refine(res, log=log, model=a.llm_model)

    placed = P.place_chords(res)   # before transposing: matches chords against the audio segments
    k_root, k_mode = res['key']
    all_chords = [c for p in parts for cs in p.chords for c in cs]
    if a.transpose == 'easy':
        t = easiest_transposition(all_chords)
    elif a.transpose == 'orig':
        t = 0
    else:
        t = int(a.transpose)
    P.transpose_parts(parts, t)
    capo = -t if t < 0 else 0

    log(f"tonacja nagrania: {key_name(k_root, k_mode)}; zapis: {key_name((k_root + t) % 12, k_mode)}"
        + (f"; kapodaster na {capo}. progu = tonacja nagrania" if capo else '')
        + (f"; o {t} półt. wyżej niż nagranie" if t > 0 else '')
        + f"; dopasowanie tekstu do nagrania: {res['matched']:.0%}")
    placed = [[[(o, c.transpose(t)) for o, c in line] for line in part] for part in placed]
    chordpro = render_chordpro(parts, placed)
    print(chordpro if a.inline else P.render(parts))

    if a.out:
        from .audio import video_id
        song = dict(song_meta)
        try:
            song['yt_video_id'] = video_id(a.source)
        except ValueError:
            pass
        song.update(P.to_hrcpsng(parts))
        Path(a.out).write_text(json.dumps({'official': {'o!_akordomat': {'song': song, 'index': 0}}, 'conf': {}},
                                          ensure_ascii=False))
        cp = Path(a.out).with_suffix('.chordpro')
        cp.write_text(chordpro)
        log(f'zapisano: {a.out} (+ chwyty przy sylabach: {cp})')


def render_chordpro(parts, placed) -> str:
    from .inline import render_inline
    out = []
    for p, pl in zip(parts, placed):
        if p.kind == 'refren':
            out.append('{start_of_chorus}')
        out += [render_inline(line, l) for line, l in zip(p.lines, pl)]
        if p.kind == 'refren':
            out.append('{end_of_chorus}')
        out.append('')
    return '\n'.join(out)


if __name__ == '__main__':
    main()

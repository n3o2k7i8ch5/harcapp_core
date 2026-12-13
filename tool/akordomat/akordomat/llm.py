"""Optional LLM pass (Claude Code CLI, `claude -p`): turns the audio evidence into a clean,
songbook-style chord layout. Falls back to the algorithmic result on any failure."""
from __future__ import annotations

import json
import re
import shutil
import subprocess

from . import pipeline as P
from .chords import key_name, parse_pl

PROMPT = """Jesteś doświadczonym redaktorem śpiewnika harcerskiego. Z nagrania piosenki automat rozpoznał akordy
(model ChordMini) i dopasował do nich tekst (Whisper). Twoje zadanie: ustalić ostateczne chwyty dla każdego wersu.

Zasady zapisu (polska notacja): dur wielką literą (C, Dis, Fis, B = B♭, H = B), moll małą (a, cis, b), septyma 7 (E7, a7),
maj7 = 7+, zmniejszony = 0. Zostań w tonacji nagrania (tonacja: {key}) — nie transponuj.
- Każdy wers dostaje listę chwytów w kolejności grania; pierwszy = chwyt na początku wersu.
- Propozycja automatu jest dobrym punktem wyjścia (trafia ok. 2/3 wersów) — zmieniaj ją tylko, gdy dowody lub
  spójność między zwrotkami wyraźnie na to wskazują. Nie wydłużaj wersów: zwykle 1–3 chwyty.
- „~” w dowodach = chwyt trzymany z poprzedniego wersu; krótki trzymany chwyt pomijamy na początku wersu.
- Części o tej samej muzyce (ta sama grupa) mają mieć identyczne chwyty w tych samych wersach.
- Krótkie wtrącenia (< ~0.5 s) to zwykle błędy rozpoznania. Upraszczaj rozszerzenia (sus, 6, 7+) do triad,
  chyba że wyraźnie dominują; septymy dominantowe (np. H7 w e-moll) zostaw, jeśli są w dowodach.
- Popraw oczywiste pomyłki rozpoznania zgodnie z harmonią i tonacją, ale nie wymyślaj akordów bez śladu w dowodach.
  Jeśli znasz tę piosenkę, możesz z tego skorzystać, ale dowody z nagrania mają pierwszeństwo.

Dowody: dla każdego wersu — linia czasu akordów w oknie wersu (akord(sekundy)) oraz propozycja automatu.

{body}

Odpowiedz WYŁĄCZNIE JSON-em: {{"parts": [[["chwyt", ...], ... jeden element na wers ...], ... jeden element na część ...]}}
Liczba części i wersów musi się zgadzać z wejściem."""


def build_body(res) -> str:
    out, k = [], 0
    for pi, p in enumerate(res['parts']):
        kind = 'REFREN' if p.kind == 'refren' else 'część'
        out.append(f'## Część {pi + 1} ({kind}, grupa {p.group})')
        for li, line in enumerate(p.lines):
            ev = ' '.join(f'{c}({d})' for c, d in res['evidence'][k]) or '—'
            prop = ' '.join(c.name() for c in p.chords[li])
            out.append(f'{li + 1}. „{line}” | dowody: {ev} | automat: {prop}')
            k += 1
    return '\n'.join(out)


def refine(res, log=print, model: str | None = 'haiku', timeout: int = 600) -> bool:
    exe = shutil.which('claude')
    if not exe:
        log('LLM: brak polecenia `claude` — pomijam')
        return False
    prompt = PROMPT.format(key=key_name(*res['key']), body=build_body(res))
    cmd = [exe, '-p', '--output-format', 'text']
    if model:
        cmd += ['--model', model]
    try:
        r = subprocess.run(cmd, input=prompt, capture_output=True, text=True, timeout=timeout)
        m = re.search(r'\{.*\}', r.stdout, re.S)
        data = json.loads(m.group(0))['parts']
    except Exception as e:
        log(f'LLM: nieudane ({e}) — zostaje wynik automatu')
        return False
    parts = res['parts']
    if len(data) != len(parts) or any(len(d) != len(p.lines) for d, p in zip(data, parts)):
        log('LLM: niezgodna liczba części/wersów — zostaje wynik automatu')
        return False
    for p, d in zip(parts, data):
        new = []
        for li, cs in enumerate(d):
            parsed = [c for c in (parse_pl(x) for x in cs) if c is not None]
            new.append(parsed if parsed or not p.lines[li].strip() else p.chords[li])
        p.chords = new
    P.fill_missing(parts)
    log('LLM: akordy dopracowane')
    return True

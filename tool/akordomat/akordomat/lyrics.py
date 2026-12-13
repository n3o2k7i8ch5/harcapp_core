"""Lyrics timing: Whisper transcription of the vocal stem + alignment of known song lines to it."""
from __future__ import annotations

import json
import re
import unicodedata
from dataclasses import dataclass
from difflib import SequenceMatcher
from pathlib import Path

import numpy as np

WHISPER_MODEL = 'large-v3-turbo'


@dataclass
class Word:
    text: str
    start: float
    end: float
    seg: int = -1              # Whisper segment index (segments usually = sung lines)


@dataclass
class LineTiming:
    start: float | None
    end: float | None          # end of the last sung word
    matched: float             # fraction of the line's words found in the recording
    words: list = None         # [(char offset in line, token, start | None, end | None)]


def transcribe(vocals: Path, language: str = 'pl') -> list[Word]:
    cache = vocals.parent / f'transcript_{language}.json'
    if cache.exists():
        return [Word(**w) for w in json.loads(cache.read_text())]
    import stable_whisper as sw
    model = sw.load_mlx_whisper(WHISPER_MODEL)
    res = model.transcribe(str(vocals), language=language, verbose=None)
    words = [Word(w.word.strip(), float(w.start), float(w.end), si)
             for si, sg in enumerate(res.segments) for w in sg.words if w.word.strip()]
    cache.write_text(json.dumps([w.__dict__ for w in words], ensure_ascii=False))
    return words


def norm(w: str) -> str:
    w = unicodedata.normalize('NFKD', w.lower())
    w = ''.join(c for c in w if not unicodedata.combining(c)).replace('ł', 'l')
    return re.sub(r'[^a-z0-9]', '', w)


def _sim(a: str, b: str) -> float:
    if not a or not b:
        return 0.0
    if a == b:
        return 1.0
    return SequenceMatcher(None, a, b).ratio()


def align_lines(lines: list[str], words: list[Word]) -> list[LineTiming]:
    """Monotonic word-level alignment (Needleman-Wunsch) of song lines to the transcript."""
    sw_words, owner, toks = [], [], []
    for li, line in enumerate(lines):
        for mt in re.finditer(r'\S+', line):
            n = norm(mt.group())
            if n:
                sw_words.append(n)
                owner.append(li)
                toks.append((mt.start(), mt.group()))
    tw = [norm(w.text) for w in words]
    n, m = len(sw_words), len(tw)
    if n == 0 or m == 0:
        return [LineTiming(None, None, 0.0) for _ in lines]

    GAP_S, GAP_T = -0.6, -0.3   # skipping a song word / an extra transcript word
    score = np.zeros((n + 1, m + 1), np.float32)
    back = np.zeros((n + 1, m + 1), np.int8)  # 0 diag, 1 up (skip song word), 2 left (skip transcript word)
    score[1:, 0] = GAP_S * np.arange(1, n + 1)
    back[1:, 0] = 1
    back[0, 1:] = 2  # leading transcript words are free (semi-global)
    sims = {}
    for i in range(1, n + 1):
        a = sw_words[i - 1]
        row_prev, row = score[i - 1], score[i]
        for j in range(1, m + 1):
            b = tw[j - 1]
            key = (a, b)
            s = sims.get(key)
            if s is None:
                s = _sim(a, b)
                sims[key] = s
            d = row_prev[j - 1] + (2.0 * s if s >= 0.55 else -1.0)
            u = row_prev[j] + GAP_S
            l = row[j - 1] + (GAP_T if i < n else 0.0)  # trailing transcript words are free
            if d >= u and d >= l:
                row[j], back[i, j] = d, 0
            elif u >= l:
                row[j], back[i, j] = u, 1
            else:
                row[j], back[i, j] = l, 2
    match = [-1] * n
    i, j = n, m
    while i > 0 and j > 0:
        b = back[i, j]
        if b == 0:
            if _sim(sw_words[i - 1], tw[j - 1]) >= 0.55:
                match[i - 1] = j - 1
            i, j = i - 1, j - 1
        elif b == 1:
            i -= 1
        else:
            j -= 1

    out = []
    for li in range(len(lines)):
        idx = [k for k in range(n) if owner[k] == li]
        hits = [(k, match[k]) for k in idx if match[k] >= 0]
        if not idx or not hits:
            out.append(LineTiming(None, None, 0.0))
            continue
        k0, j0 = hits[0]
        k1, j1 = hits[-1]
        start = words[j0].start
        if k0 != idx[0]:  # first words of the line not recognised: extrapolate
            start = max(0.0, start - 0.35 * (k0 - idx[0]))
        end = words[j1].end
        if k1 != idx[-1]:
            end = end + 0.35 * (idx[-1] - k1)
        wt = [(toks[k][0], toks[k][1], words[match[k]].start if match[k] >= 0 else None,
               words[match[k]].end if match[k] >= 0 else None) for k in idx]
        out.append(LineTiming(start, end, len(hits) / len(idx), wt))
    _fix_monotonic(out)
    return out


def _fix_monotonic(t: list[LineTiming]):
    last = -1.0
    for x in t:
        if x.start is not None and x.start < last:
            x.start, x.end, x.matched, x.words = None, None, 0.0, None
        elif x.start is not None:
            last = x.start


def lines_from_transcript(words: list[Word], max_chars: int = 38, part_gap: float = 4.0) -> list[list[tuple[str, float, float, list]]]:
    """Without a known text: parts/lines from the transcript (Whisper segments, pauses, length)."""
    if words and words[0].seg < 0:  # old cache without segments
        for i, w in enumerate(words):
            w.seg = i // 6
    lines, cur = [], []
    for w in words:
        if cur and (w.seg != cur[-1].seg or w.start - cur[-1].end > 1.0):
            lines.append(cur)
            cur = []
        cur.append(w)
    if cur:
        lines.append(cur)
    # split too long lines at punctuation / the middle
    split = []
    stack = list(reversed(lines))
    while stack:
        ln = stack.pop()
        if sum(len(w.text) + 1 for w in ln) <= max_chars or len(ln) < 4:
            split.append(ln)
            continue
        mid = len(ln) // 2
        cand = [i for i in range(2, len(ln) - 1) if re.search(r'[,.;:!?]$', ln[i - 1].text)]
        cut = min(cand, key=lambda i: abs(i - mid)) if cand else mid
        stack += [ln[cut:], ln[:cut]]
    parts, cur_part = [], []
    for ln in split:
        if cur_part and ln[0].start - cur_part[-1][-1].end > part_gap:
            parts.append(cur_part)
            cur_part = []
        cur_part.append(ln)
    if cur_part:
        parts.append(cur_part)
    out = []
    for part in parts:
        pl = []
        for ln in part:
            txt, wl = '', []
            for w in ln:
                if txt:
                    txt += ' '
                wl.append((len(txt), w.text, w.start, w.end))
                txt += w.text
            pl.append((txt, ln[0].start, ln[-1].end, wl))
        out.append(pl)
    return out


_MLX = {}


def _mlx_model():
    if 'm' not in _MLX:
        import stable_whisper as sw
        _MLX['m'] = sw.load_mlx_whisper(WHISPER_MODEL)
    return _MLX['m']


def fill_gaps(lines: list[str], timings: list[LineTiming], vocals: Path, language: str = 'pl',
              min_matched: float = 0.34) -> list[LineTiming]:
    """Lines the transcript missed (Whisper often skips the first verse or hallucinates over an intro)
    are force-aligned with the known text inside the gap between well-matched neighbours."""
    import whisper
    good = [bool(l.strip()) and t.start is not None and t.matched >= min_matched for l, t in zip(lines, timings)]
    runs, k = [], 0
    while k < len(lines):
        if not good[k] and lines[k].strip():
            j = k
            while j + 1 < len(lines) and not good[j + 1]:
                j += 1
            runs.append((k, j))
            k = j + 1
        else:
            k += 1
    if not runs:
        return timings
    audio = whisper.load_audio(str(vocals))
    dur = len(audio) / 16000
    out = list(timings)
    for a, b in runs:
        t_a = next((timings[i].end for i in range(a - 1, -1, -1) if good[i]), 0.0)
        t_b = next((timings[i].start for i in range(b + 1, len(lines)) if good[i]), dur)
        idx = [i for i in range(a, b + 1) if lines[i].strip()]
        if t_b - t_a < 1.0 * len(idx) or not idx:
            continue
        clip = audio[int(t_a * 16000):int(t_b * 16000)]
        try:
            res = _mlx_model().align(clip, '\n'.join(lines[i] for i in idx), language=language,
                                     original_split=True, verbose=None)
        except Exception:
            continue
        segs = [s for s in res.segments if s.text.strip()]
        if len(segs) != len(idx):
            continue
        for i, sg in zip(idx, segs):
            toks = [(m.start(), m.group()) for m in re.finditer(r'\S+', lines[i])]
            ws = [w for w in sg.words if w.word.strip()]
            wt = [(o, tok, t_a + w.start, t_a + w.end) for (o, tok), w in zip(toks, ws)] if len(ws) == len(toks) else None
            out[i] = LineTiming(t_a + sg.start, t_a + sg.end, 0.5, wt)
    _fix_monotonic(out)
    return out


_MMS = {}


def mms_refine(lines: list[str], timings: list[LineTiming], vocals: Path, pad: float = 0.8) -> list[LineTiming]:
    """Re-time each line with the MMS wav2vec2 forced aligner (character-level CTC, works for Polish via
    romanisation) inside a window around the Whisper estimate. '*' tokens absorb neighbouring singing."""
    import torch
    import whisper
    from torchaudio.pipelines import MMS_FA as bundle
    if 'm' not in _MMS:
        _MMS['m'] = bundle.get_model(with_star=True).eval()
        _MMS['tok'] = bundle.get_tokenizer()
        _MMS['al'] = bundle.get_aligner()
    model, tokenizer, aligner = _MMS['m'], _MMS['tok'], _MMS['al']
    audio = torch.from_numpy(whisper.load_audio(str(vocals)))
    sr = 16000
    out = list(timings)
    starts = [t.start for t in timings]
    for k, (line, t) in enumerate(zip(lines, timings)):
        if not line.strip() or t.start is None:
            continue
        toks = [(m.start(), m.group(), norm(m.group())) for m in re.finditer(r'\S+', line)]
        toks = [x for x in toks if x[2]]
        if not toks:
            continue
        prev_end = next((timings[j].end for j in range(k - 1, -1, -1) if timings[j].end is not None), None)
        nxt = next((starts[j] for j in range(k + 1, len(lines)) if starts[j] is not None), None)
        a = max(0.0, t.start - pad if prev_end is None else min(t.start - 0.2, max(prev_end - 0.3, t.start - pad)))
        b = (t.end + pad) if nxt is None else max(nxt + 0.3, t.end + 0.2)
        clip = audio[int(a * sr):int(b * sr)]
        if len(clip) < sr * 0.5:
            continue
        try:
            with torch.inference_mode():
                emission, _ = model(clip[None])
            spans = aligner(emission[0], tokenizer(['*'] + [x[2] for x in toks] + ['*']))
        except Exception:
            continue
        ratio = len(clip) / emission.shape[1] / sr
        spans = spans[1:-1]
        if len(spans) != len(toks):
            continue
        wt = [(o, tok, a + sp[0].start * ratio, a + sp[-1].end * ratio) for (o, tok, _), sp in zip(toks, spans)]
        out[k] = LineTiming(wt[0][2], wt[-1][3], t.matched, wt)
    _fix_monotonic(out)
    return out


def mms_cached(lines: list[str], timings: list[LineTiming], vocals: Path) -> list[LineTiming]:
    import hashlib
    h = hashlib.sha1(json.dumps([lines, [(t.start, t.end) for t in timings]]).encode()).hexdigest()[:12]
    cache = vocals.parent / f'mms_{h}.json'
    if cache.exists():
        return [LineTiming(d['start'], d['end'], d['matched'], [tuple(w) for w in d['words']] if d['words'] else None)
                for d in json.loads(cache.read_text())]
    out = mms_refine(lines, timings, vocals)
    cache.write_text(json.dumps([t.__dict__ for t in out], ensure_ascii=False))
    return out

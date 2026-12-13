"""YouTube/audio + lyrics -> chords per lyric line, in harcapp (.hrcpsng) layout."""
from __future__ import annotations

import json
import re
from collections import Counter
from dataclasses import dataclass, field
from pathlib import Path

import numpy as np

from . import audio as A
from . import chordlm, chordrec, lyrics
from .chords import Chord, Segment, decode, decode_beats, easiest_transposition, estimate_key, key_name


@dataclass
class Params:
    chord_source: str = 'mix'        # mix | accomp  (accomp = no_vocals stem)
    separator: str = 'roformer'      # roformer | htdemucs — vocal stem for Whisper/MMS (accomp only if chord_source uses it)
    models: str = 'btc+2e1d'         # ChordMini models to average: btc, 2e1d
    tuning: bool = False             # correct the CQT for recordings not tuned to A=440
    tta: int = 0                     # pitch-shift test-time augmentation: ±1..±tta semitones
    switch_penalty: float = 5.0
    ext_threshold: float = 1.1
    shift: float = 0.25               # line window starts this long after the first word (pickup syllables)
    post: float = 2.0                # seconds after the last word that still belong to the line
    head_skip: float = 0.35          # chord sounding only in the first N s of a line = previous chord held over pickup
    carry_max: float = 0.0           # chord held over from the previous line, sounding < N s into this one, is dropped
    min_dur: float = 0.6            # shorter chord passages inside a line are dropped
    min_frac: float = 0.0
    consistency: bool = True
    beat_sync: bool = True          # one chord per beat (Beat This! beat tracker)
    beat_switch: float = 1.0         # Viterbi penalty per chord change (beat-synchronous)
    subdiv: int = 2                  # beat subdivisions
    rep_avg: bool = True            # average posteriors over repeated lines (same group + line index)
    rep_penalty: float = 2.0         # Viterbi switch penalty on the averaged 0.1 s grid
    mms: bool = True                # re-time lines with the MMS forced aligner (wav2vec2)
    lm_weight: float = 0.0           # chord-transition prior learned from the songbook (beat_sync only)
    lm_exclude: tuple = ()           # song ids left out of the prior (evaluation)
    synth_weight: float = 0.0        # analysis by synthesis: synthetic guitar strums vs accompaniment spectrum
    synth_margin: float = 1.0        # apply synthesis evidence only where top-2 posterior margin < this
    bass_weight: float = 0.0         # bass-stem root evidence (Demucs 4-stem)
    max_chords: int = 4              # longer per-line sequences are checked for a repeated cycle
    key_weight: float = 1.0          # pull towards chords typical for the estimated key


@dataclass
class Part:
    kind: str                         # 'refren' | 'part'
    lines: list[str]
    group: int = -1                   # parts with the same music
    chords: list[list[Chord]] = field(default_factory=list)


# ---------------------------------------------------------------- song input

def parts_from_song(song: dict) -> list[Part]:
    out = []
    for p in song['parts']:
        if 'refren' in p:
            out.append(Part('refren', song['refren']['text'].split('\n')))
        else:
            out.append(Part('part', p['text'].split('\n')))
    return out


_REF_HDR = re.compile(r'^\s*\[?\s*(ref(ren)?|r|chorus)\s*[\]:.]?\s*$', re.I)


def parts_from_text(text: str) -> list[Part]:
    """Blank line separates parts. A part starting with a line 'Ref:' is the chorus;
    a lone 'Ref:' later repeats it."""
    parts, refren = [], None
    for block in re.split(r'\n\s*\n', text.strip()):
        lines = [l.strip() for l in block.strip().split('\n') if l.strip()]
        if not lines:
            continue
        if _REF_HDR.match(lines[0]):
            body = lines[1:]
            if body:
                refren = body
            if refren:
                parts.append(Part('refren', list(refren)))
            continue
        parts.append(Part('part', lines))
    return parts


def assign_groups(parts: list[Part]):
    """Refrens share a group; verses share a group when their line counts agree."""
    by_len = {}
    for p in parts:
        if p.kind == 'refren':
            p.group = 0
        else:
            p.group = by_len.setdefault(len(p.lines), len(by_len) + 1)


# ---------------------------------------------------------------- analysis

def accomp_audio(audio_path: Path) -> np.ndarray:
    _, accomp = A.separate(audio_path)
    return chordrec.load_audio(accomp)


def analyse_audio(audio_path: Path, params: Params):
    """Frame chord probabilities averaged over models, sources (mix/accomp) and pitch-shift TTA.
    Every (source, model, shift) result is cached."""
    d = audio_path.parent
    out = []
    shifts = [0] + [s for k in range(1, params.tta + 1) for s in (k, -k)]
    for src in params.chord_source.split('+'):
        feats = None
        for m in params.models.split('+'):
            for sh in shifts:
                tag = f'{src}_{m}' + (f'_s{sh:+d}' if sh else '') + ('_tuned' if params.tuning else '') \
                    + ('_rof' if src == 'accomp' and params.separator == 'roformer' else '')
                cache = d / f'chord_probs_{tag}.npy'
                if cache.exists():
                    out.append(np.load(cache))
                    continue
                if feats is None:
                    vocals, accomp = A.separate(audio_path, params.separator)
                    y = chordrec.load_audio(accomp if src == 'accomp' else audio_path)
                    feats = chordrec.features(y, chordrec.estimate_tuning(accomp_audio(audio_path)) if params.tuning else 0.0)
                p = chordrec._probs_one(m, chordrec.shift_features(feats, sh))
                p = chordrec.unshift_probs(p, sh)
                np.save(cache, p)
                out.append(p)
    n = min(len(p) for p in out)
    return np.mean([p[:n] for p in out], axis=0)


def chords_in_window(segs: list[Segment], t0: float, t1: float, params: Params) -> list[Chord]:
    items = []
    for s in segs:
        a, b = max(s.start, t0), min(s.end, t1)
        if b - a <= 0 or s.chord.is_none:
            continue
        items.append([s.chord, a, b, s.start < t0 - 0.05])
    if not items:
        # nothing sounding: take the chord just before
        prev = [s for s in segs if s.start < t0 and not s.chord.is_none]
        return [prev[-1].chord] if prev else []
    # held-over chord at the very start of the line (pickup syllables)
    if len(items) > 1 and items[0][2] - items[0][1] < max(params.head_skip, params.carry_max if items[0][3] else 0) \
            and items[0][1] <= t0 + 1e-6:
        items = items[1:]
    total = sum(it[2] - it[1] for it in items)
    keep = [it for it in items if (it[2] - it[1]) >= params.min_dur and (it[2] - it[1]) >= params.min_frac * total]
    if not keep:
        keep = [max(items, key=lambda it: it[2] - it[1])]
    seq = []
    for c, *_ in keep:
        if not seq or seq[-1] != c:
            seq.append(c)
    return compress_cycles(seq, params.max_chords)


def compress_cycles(seq: list[Chord], max_len: int) -> list[Chord]:
    """A line collecting a repeated progression (A h G A h G A) keeps one cycle."""
    if len(seq) <= max_len:
        return seq
    for period in range(2, len(seq) // 2 + 1):
        if all(seq[i] == seq[i - period] for i in range(period, len(seq))):
            return seq[:period]
    return seq


def window_evidence(segs: list[Segment], t0: float, t1: float) -> list[tuple[str, float]]:
    """Chord timeline of a line window, for review/LLM; a chord held over from before is marked with '~'."""
    out = []
    for s in segs:
        a, b = max(s.start, t0), min(s.end, t1)
        if b - a > 0.05:
            out.append((('~' if s.start < t0 - 0.05 else '') + s.chord.name(), round(b - a, 1)))
    return out


def flat_lines(parts: list[Part]):
    for pi, p in enumerate(parts):
        for li, line in enumerate(p.lines):
            yield pi, li, line


_MEMO: dict = {}


def _memo(key, fn):
    if key not in _MEMO:
        _MEMO[key] = fn()
    return _MEMO[key]


def run(source: str, parts: list[Part] | None, params: Params = Params(), language: str = 'pl', log=print):
    audio_path = A.local_audio(source) if Path(source).expanduser().exists() else A.fetch_youtube(source)
    log(f'audio: {audio_path}')
    probs = _memo(('probs', audio_path, params.separator, params.chord_source, params.models, params.tta, params.tuning), lambda: analyse_audio(audio_path, params))
    extra = None
    if params.bass_weight > 0:
        from .harmony import bass_root_evidence
        extra = _memo(('bass', audio_path, params.bass_weight),
                      lambda: params.bass_weight * bass_root_evidence(audio_path, len(probs)))
    if params.synth_weight > 0:
        from .harmony import synth_evidence
        ev = _memo(('synth', audio_path), lambda: synth_evidence(audio_path, len(probs)))
        if params.synth_margin < 1.0:  # only as a tie-breaker where the model hesitates between two chords
            from .chords import _family_probs
            fp = np.sort(_family_probs(probs), axis=1)
            ev = ev * ((fp[:, -1] - fp[:, -2]) < params.synth_margin)[:, None]
        extra = params.synth_weight * ev if extra is None else extra + params.synth_weight * ev
    if params.beat_sync:
        from .beats import beats
        bt, _ = _memo(('beats', audio_path), lambda: beats(audio_path))
        lm = _memo(('lm', params.lm_exclude), lambda: chordlm.train(set(params.lm_exclude))) if params.lm_weight > 0 else None
        segs = _memo(('bsegs', audio_path, params.separator, params.chord_source, params.models, params.tta, params.tuning, params.beat_switch, params.ext_threshold, params.key_weight,
                      params.subdiv, params.lm_weight, params.lm_exclude, params.bass_weight, params.synth_weight, params.synth_margin),
                     lambda: decode_beats(probs, bt, params.beat_switch, params.ext_threshold, params.key_weight, params.subdiv,
                                          lm, params.lm_weight, extra))
    else:
        segs = _memo(('segs', audio_path, params.separator, params.chord_source, params.models, params.tta, params.tuning, params.switch_penalty, params.ext_threshold, params.key_weight),
                     lambda: decode(probs, params.switch_penalty, params.ext_threshold, key_weight=params.key_weight))
    vocals, _ = A.separate(audio_path, params.separator)
    words = _memo(('words', vocals, language), lambda: lyrics.transcribe(vocals, language))
    log(f'transkrypcja: {len(words)} słów')

    if parts is None:  # no lyrics given: lines from the transcript
        parts, timings = [], []
        for tp in lyrics.lines_from_transcript(words):
            parts.append(Part('part', [lyrics_cap(t) for t, *_ in tp]))
            timings += [lyrics.LineTiming(s, e, 1.0, wl) for _, s, e, wl in tp]
    else:
        flat = [line for _, _, line in flat_lines(parts)]
        timings = _memo(('align', vocals, tuple(flat)),
                        lambda: lyrics.fill_gaps(flat, lyrics.align_lines(flat, words), vocals, language))
        if params.mms:
            base = timings
            timings = _memo(('mms', vocals, tuple(flat)), lambda: lyrics.mms_cached(flat, base, vocals))
        parts = [Part(p.kind, list(p.lines)) for p in parts]
    assign_groups(parts)

    flat_idx = list(flat_lines(parts))
    n = len(flat_idx)
    starts = [t.start for t in timings]
    raw: list[list[Chord] | None] = []
    evidence: list[list[tuple[str, float]]] = []
    windows: list[tuple[float | None, float | None]] = []
    for k, (pi, li, line) in enumerate(flat_idx):
        t = timings[k]
        if not line.strip() or t.start is None:
            raw.append([] if not line.strip() else None)
            evidence.append([])
            windows.append((t.start, None))
            continue
        nxt = next((starts[j] for j in range(k + 1, n) if starts[j] is not None), None)
        t0 = t.start + params.shift
        end = t.end + params.post
        if nxt is not None:
            end = min(end, nxt + params.shift)
        end = max(end, t0 + 0.5)
        raw.append(chords_in_window(segs, t0, end, params))
        evidence.append(window_evidence(segs, t0, end))
        windows.append((t.start, end))

    # fill per part
    for p in parts:
        p.chords = []
    for k, (pi, li, line) in enumerate(flat_idx):
        parts[pi].chords.append(raw[k])

    if params.rep_avg:
        repeat_average(parts, flat_idx, windows, probs, segs, raw, params, extra=extra)
        for p in parts:
            p.chords = []
        for k, (pi, li, line) in enumerate(flat_idx):
            parts[pi].chords.append(raw[k])
    if params.consistency:
        make_consistent(parts)
    fill_missing(parts)

    key_root, key_mode = estimate_key(segs)
    return {
        'audio': str(audio_path),
        'parts': parts,
        'segments': segs,
        'timings': timings,
        'words': words,
        'evidence': evidence,
        'windows': windows,
        'key': (key_root, key_mode),
        'matched': float(np.mean([t.matched for t in timings])) if timings else 0.0,
    }


def place_chords(res) -> list[list[list]]:
    """Per part, per line: [(char offset, Chord)] — where each chord change falls in the text."""
    from .inline import place_line
    out, k = [], 0
    for p in res['parts']:
        lines = []
        for li, line in enumerate(p.lines):
            t = res['timings'][k]
            t0, t1 = res['windows'][k]
            lines.append(place_line(p.chords[li], t.words, res['segments'], t0, t1, line))
            k += 1
        out.append(lines)
    return out


def repeat_average(parts, flat_idx, windows, probs, segs, raw, params: Params, step: float = 0.1, pre: float = 1.0,
                   extra: np.ndarray | None = None):
    """Lines with the same music (same group, same line index) are heard several times: average the chord
    posteriors of all occurrences on a line-relative time grid and decode them once."""
    from .chords import _family_probs, _state_chord, key_prior, viterbi
    fam = _family_probs(probs)
    prior = np.log(key_prior(*estimate_key(segs))) if params.key_weight > 0 else 0.0
    occ: dict[tuple[int, int], list[int]] = {}
    for k, (pi, li, line) in enumerate(flat_idx):
        t0, t1 = windows[k]
        if line.strip() and t0 is not None and t1 is not None:
            occ.setdefault((parts[pi].group, li), []).append(k)
    T = len(probs)
    for key, ks in occ.items():
        if len(ks) < 2:
            continue
        spans = [(windows[k][0] + params.shift, windows[k][1]) for k in ks]
        L = float(np.median([b - a for a, b in spans]))
        if L <= 0.3:
            continue
        v = np.arange(-pre, L, step)
        acc_f = np.zeros((len(v), fam.shape[1]))
        acc_e = np.zeros((len(v), fam.shape[1]))
        acc_p = np.zeros((len(v), probs.shape[1]))
        for a, b in spans:
            t = np.where(v < 0, a + v, a + v / L * (b - a))
            idx = np.clip((t / chordrec.FRAME).astype(int), 0, T - 1)
            acc_f += fam[idx]
            acc_p += probs[idx]
            if extra is not None:
                acc_e += extra[np.minimum(idx, len(extra) - 1)]
        acc_f /= len(spans)
        acc_p /= len(spans)
        path = viterbi(np.log(acc_f + 1e-6) + params.key_weight * prior + acc_e / len(spans), params.rep_penalty)
        vsegs, s0 = [], 0
        for i in range(1, len(path) + 1):
            if i == len(path) or path[i] != path[s0]:
                ch = _state_chord(int(path[s0]), acc_p[s0:i].mean(0), params.ext_threshold)
                vsegs.append(Segment(float(v[s0]), float(v[i - 1] + step), ch, float(acc_f[s0:i, path[s0]].mean())))
                s0 = i
        # line-relative time is stretched to the median length, so min_dur etc. keep their meaning
        chords = chords_in_window(vsegs, 0.0, L, params)
        for k in ks:
            raw[k] = list(chords)


def lyrics_cap(s: str) -> str:
    s = re.sub(r'[.,;:]+$', '', s.strip())
    return s[:1].upper() + s[1:]


def make_consistent(parts: list[Part]):
    """Same-music parts get the same chords: per line, the most frequent chord sequence
    across occurrences (ties -> the longest/most informative)."""
    groups: dict[int, list[Part]] = {}
    for p in parts:
        groups.setdefault(p.group, []).append(p)
    for g, ps in groups.items():
        if len(ps) < 2:
            continue
        nlines = len(ps[0].lines)
        for li in range(nlines):
            seqs = [tuple(p.chords[li]) for p in ps if p.chords[li]]
            if not seqs:
                continue
            cnt = Counter(seqs)
            top = max(cnt.values())
            cands = [s for s, c in cnt.items() if c == top]
            if len(cands) > 1:
                # tie: score each candidate by how many of its chords appear in other occurrences
                allc = Counter(c for s in seqs for c in set(s))
                cands.sort(key=lambda s: (-sum(allc[c] for c in s) / len(s), -len(s)))
            best = list(cands[0])
            for p in ps:
                p.chords[li] = list(best)


def fill_missing(parts: list[Part]):
    last = None
    pending = []
    for p in parts:
        for li, line in enumerate(p.lines):
            cs = p.chords[li]
            if not line.strip():
                p.chords[li] = []
                continue
            if cs:
                if pending:
                    for (pp, ll) in pending:
                        pp.chords[ll] = [cs[0]]
                    pending = []
                last = cs[-1]
            elif last is not None:
                p.chords[li] = [last]
            else:
                pending.append((p, li))


# ---------------------------------------------------------------- output

def transpose_parts(parts: list[Part], t: int):
    for p in parts:
        p.chords = [[c.transpose(t) for c in cs] for cs in p.chords]


def to_hrcpsng(parts: list[Part]) -> dict:
    song = {'refren': None, 'parts': []}
    for p in parts:
        text = '\n'.join(p.lines)
        chords = '\n'.join(' '.join(c.name() for c in cs) for cs in p.chords)
        if p.kind == 'refren':
            if song['refren'] is None:
                song['refren'] = {'text': text, 'chords': chords, 'shift': True}
            song['parts'].append({'refren': 1})
        else:
            song['parts'].append({'text': text, 'chords': chords, 'shift': False})
    return song


def render(parts: list[Part]) -> str:
    out = []
    for p in parts:
        if p.kind == 'refren':
            out.append('Ref:')
        width = max((len(l) for l in p.lines), default=0)
        for line, cs in zip(p.lines, p.chords):
            out.append(f'{line:<{width}}   {" ".join(c.name() for c in cs)}')
        out.append('')
    return '\n'.join(out)

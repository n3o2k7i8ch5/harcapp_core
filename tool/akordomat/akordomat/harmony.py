"""Harmonic evidence from separated stems: bass root, analysis-by-synthesis chord verification."""
from __future__ import annotations

from pathlib import Path

import numpy as np

from .chordrec import HOP, SR


def bass_stem(audio_path: Path) -> Path:
    """4-stem Demucs (vocals/drums/bass/other); bass.wav cached next to the audio."""
    d = audio_path.parent
    if not (d / 'bass.wav').exists():
        import subprocess, sys, shutil
        r = subprocess.run([sys.executable, '-m', 'demucs', '-n', 'htdemucs', '-d', 'mps', '-o', str(d / 'sep4'), str(audio_path)],
                           capture_output=True, text=True)
        sep = d / 'sep4' / 'htdemucs' / audio_path.stem
        for st in ('bass', 'drums', 'other'):
            (sep / f'{st}.wav').rename(d / f'{st}.wav')
        shutil.rmtree(d / 'sep4', ignore_errors=True)
    return d / 'bass.wav'


def bass_chroma(audio_path: Path, n_frames: int) -> tuple[np.ndarray, np.ndarray]:
    """(T x 12) pitch-class distribution of the bass stem (E1..E4) and (T,) relative loudness, on the chord frame grid."""
    import librosa
    y, _ = librosa.load(str(bass_stem(audio_path)), sr=SR, mono=True)
    C = np.abs(librosa.cqt(y, sr=SR, hop_length=HOP, fmin=librosa.note_to_hz('E1'), n_bins=36, bins_per_octave=12))
    # fold to pitch classes (E1 = pitch class 4)
    chroma = np.zeros((12, C.shape[1]))
    for b in range(36):
        chroma[(4 + b) % 12] += C[b] ** 2
    energy = chroma.sum(0)
    chroma = chroma / (energy + 1e-9)
    loud = energy / (np.percentile(energy, 95) + 1e-9)
    T = min(n_frames, chroma.shape[1])
    out_c = np.full((n_frames, 12), 1 / 12)
    out_l = np.zeros(n_frames)
    out_c[:T] = chroma[:, :T].T
    out_l[:T] = np.clip(loud[:T], 0, 1)
    return out_c, out_l


def bass_root_evidence(audio_path: Path, n_frames: int, floor: float = 0.08) -> np.ndarray:
    """(T x 37) log-evidence that the chord root equals the sounding bass pitch class; silent bass -> 0."""
    from scipy.ndimage import uniform_filter1d
    c, loud = bass_chroma(audio_path, n_frames)
    c = uniform_filter1d(c, size=5, axis=0)          # ~0.5 s smoothing (bass often alternates root/fifth)
    ev = np.log(c + floor) - np.log(1 / 12 + floor)   # 0 for a flat distribution
    ev *= loud[:, None]
    out = np.zeros((n_frames, 37))
    for r in range(12):
        out[:, r * 3:(r + 1) * 3] = ev[:, r:r + 1]
    return out


# ---- analysis by synthesis: synthetic guitar strums vs the accompaniment spectrum ------------------

def _karplus_strong(freq: float, dur: float, sr: int, rng) -> np.ndarray:
    n = int(dur * sr)
    period = max(2, int(round(sr / freq)))
    buf = rng.uniform(-1, 1, period)
    out = np.empty(n)
    for i in range(n):
        out[i] = buf[i % period]
        buf[i % period] = 0.996 * 0.5 * (buf[i % period] + buf[(i + 1) % period])
    return out


def guitar_voicing(root: int, family: str) -> list[int]:
    """MIDI notes of a guitar-like voicing: bass root in E2..D#3, then fifth, octave, third, fifth, octave."""
    bass = 40 + (root - 4) % 12
    third = 3 if family in ('min', 'dim') else 4
    fifth = 6 if family == 'dim' else 7
    return [bass, bass + fifth, bass + 12, bass + 12 + third, bass + 12 + fifth, bass + 24]


def synth_chord(root: int, family: str, dur: float = 1.5, seed: int = 0) -> np.ndarray:
    rng = np.random.default_rng(seed)
    y = np.zeros(int((dur + 0.1) * SR))
    for k, m in enumerate(guitar_voicing(root, family)):   # downstroke, 15 ms between strings
        s = _karplus_strong(440 * 2 ** ((m - 69) / 12), dur, SR, rng)
        o = int(k * 0.015 * SR)
        y[o:o + len(s)] += s
    return y / (np.abs(y).max() + 1e-9)


_TEMPL = {}


def chord_templates(lo: int = 28, hi: int = 112) -> np.ndarray:
    """(37 x bins) z-scored mean log-CQT of the synthetic strums (bins lo:hi of the 144-bin, 24/oct CQT from C1)."""
    if (lo, hi) not in _TEMPL:
        from .chordrec import features
        from .chords import FAMILIES
        T = np.zeros((37, hi - lo))
        for r in range(12):
            for fi, fam in enumerate(FAMILIES):
                f = features(synth_chord(r, fam).astype(np.float32))[:, lo:hi].mean(0)
                T[r * 3 + fi] = (f - f.mean()) / (f.std() + 1e-9)
        _TEMPL[(lo, hi)] = T
    return _TEMPL[(lo, hi)]


def synth_evidence(audio_path: Path, n_frames: int, lo: int = 28, hi: int = 112, smooth: int = 5) -> np.ndarray:
    """(T x 37) correlation of the accompaniment spectrum with each synthetic chord, centred per frame."""
    from scipy.ndimage import uniform_filter1d
    from .chordrec import features, load_audio
    from . import audio as A
    _, accomp = A.separate(audio_path)
    X = features(load_audio(accomp))[:, lo:hi]
    X = uniform_filter1d(X, size=smooth, axis=0)
    X = (X - X.mean(1, keepdims=True)) / (X.std(1, keepdims=True) + 1e-9)
    corr = X @ chord_templates(lo, hi).T / (hi - lo)          # T x 37
    corr -= corr.mean(1, keepdims=True)
    out = np.zeros((n_frames, 37))
    T = min(n_frames, len(corr))
    out[:T] = corr[:T]
    return out

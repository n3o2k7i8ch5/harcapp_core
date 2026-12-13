"""Frame-level chord probabilities from ChordMini models (BTC + ChordNet 2E1D).

Returns a (frames x 170) probability matrix in ChordMini's vocabulary:
index = root*14 + quality (root 0=C .. 11=B), 168 = X, 169 = N.
"""
from __future__ import annotations

import argparse
import os
import sys
from functools import lru_cache
from pathlib import Path

import numpy as np

VENDOR = Path(__file__).resolve().parents[1] / 'vendor' / 'ChordMini'
if str(VENDOR) not in sys.path:
    sys.path.insert(0, str(VENDOR))
if str(VENDOR / 'src') not in sys.path:
    sys.path.insert(0, str(VENDOR / 'src'))

QUALITIES = ['min', 'maj', 'dim', 'aug', 'min6', 'maj6', 'min7', 'minmaj7',
             'maj7', '7', 'dim7', 'hdim7', 'sus2', 'sus4']
N_CLASSES = 170
SR = 22050
HOP = 2048
FRAME = HOP / SR

MODELS = {
    'btc': ('BTC', 'checkpoints/btc_model_best.pth'),
    '2e1d': ('ChordNet', 'checkpoints/2e1d_model_best.pth'),
}


@lru_cache(maxsize=None)
def _load(name: str):
    import torch
    from src.models import load_model
    from src.utils import HParams, get_device
    from src.evaluation.test import _resolve_seq_len
    from src.evaluation.utils.common import extract_norm_stats

    model_type, ckpt = MODELS[name]
    ckpt = str(VENDOR / ckpt)
    config = HParams.load(str(VENDOR / 'config' / 'ChordMini.yaml'))
    device = get_device()
    args = argparse.Namespace(model_type=model_type)
    model, _, _ = load_model(ckpt, model_type, config, device, args)
    model.eval()
    mean, std = extract_norm_stats(ckpt)
    seq_len = _resolve_seq_len(config, model, ckpt)
    return model, mean, std, seq_len, model_type


def estimate_tuning(audio: np.ndarray) -> float:
    """Deviation from A=440 in fractions of a 24-bin/octave CQT bin (what librosa.cqt(tuning=) expects)."""
    import librosa
    t36 = float(librosa.estimate_tuning(y=audio, sr=SR, bins_per_octave=36))  # fractions of 1/3 semitone
    return t36 * 24 / 36


def features(audio: np.ndarray, tuning: float = 0.0) -> np.ndarray:
    import librosa
    cqt = librosa.cqt(audio, sr=SR, n_bins=144, bins_per_octave=24, hop_length=HOP,
                      fmin=librosa.note_to_hz('C1'), tuning=tuning)
    return np.log(np.abs(cqt) + 1e-6).T.astype(np.float32)


def _probs_one(name: str, feats: np.ndarray) -> np.ndarray:
    import torch
    model, mean, std, seq_len, model_type = _load(name)
    device = next(model.parameters()).device
    n = feats.shape[0]
    stride = max(1, seq_len // 2)
    pad = (seq_len - n % stride) % stride + seq_len
    padded = np.pad(feats, ((0, pad), (0, 0)))
    starts = list(range(0, max(1, n), stride))
    acc = np.zeros((n, N_CLASSES), np.float32)
    cnt = np.zeros(n, np.float32)
    mean_t = torch.as_tensor(mean, dtype=torch.float32, device=device)
    std_t = torch.as_tensor(std, dtype=torch.float32, device=device)
    with torch.no_grad():
        for b in range(0, len(starts), 16):
            batch = starts[b:b + 16]
            x = torch.from_numpy(np.stack([padded[s:s + seq_len] for s in batch])).to(device)
            x = (x - mean_t) / (std_t + 1e-8)
            out = model(x)
            logits = out[0] if isinstance(out, tuple) else out
            p = torch.softmax(logits.float(), dim=-1).cpu().numpy()
            for i, s in enumerate(batch):
                valid = min(seq_len, n - s)
                if valid <= 0:
                    continue
                acc[s:s + valid] += p[i, :valid]
                cnt[s:s + valid] += 1
    return acc / np.maximum(cnt, 1)[:, None]


def chord_probs(audio: np.ndarray, models=('btc', '2e1d')) -> np.ndarray:
    """audio: mono float32 at 22050 Hz."""
    feats = features(audio)
    return np.mean([_probs_one(m, feats) for m in models], axis=0)


def load_audio(path: str | os.PathLike) -> np.ndarray:
    import librosa
    audio, _ = librosa.load(str(path), sr=SR, mono=True)
    return audio


def shift_features(feats: np.ndarray, semitones: int) -> np.ndarray:
    """Pitch-shift a log-CQT (24 bins/octave) by whole semitones; empty bins get the floor value."""
    k = 2 * semitones
    out = np.full_like(feats, np.log(1e-6))
    if k > 0:
        out[:, k:] = feats[:, :-k]
    elif k < 0:
        out[:, :k] = feats[:, -k:]
    else:
        out[:] = feats
    return out


def unshift_probs(p: np.ndarray, semitones: int) -> np.ndarray:
    """Probabilities from audio shifted by +s semitones -> original pitch (root r+s -> r)."""
    out = p.copy()
    roots = p[:, :168].reshape(len(p), 12, 14)
    out[:, :168] = np.roll(roots, -semitones, axis=1).reshape(len(p), 168)
    return out

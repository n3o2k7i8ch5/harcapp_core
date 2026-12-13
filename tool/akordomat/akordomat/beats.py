"""Beat tracking with Beat This! (Foscarin et al., ISMIR 2024), cached per recording."""
from __future__ import annotations

from pathlib import Path

import numpy as np

_M = {}


def beats(audio: Path) -> tuple[np.ndarray, np.ndarray]:
    cache = audio.parent / 'beats.npz'
    if cache.exists():
        z = np.load(cache)
        return z['beats'], z['downbeats']
    import torch
    from beat_this.inference import File2Beats
    if 'm' not in _M:
        _M['m'] = File2Beats(checkpoint_path='final0', device='mps' if torch.backends.mps.is_available() else 'cpu', dbn=False)
    b, d = _M['m'](str(audio))
    np.savez(cache, beats=np.asarray(b), downbeats=np.asarray(d))
    return np.asarray(b), np.asarray(d)

"""Downloading YouTube audio and separating vocals (cached per video)."""
from __future__ import annotations

import re
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CACHE = ROOT / 'cache'

_YT_ID = re.compile(r'(?:v=|youtu\.be/|shorts/|embed/|live/)([A-Za-z0-9_-]{11})')


def video_id(url_or_id: str) -> str:
    s = url_or_id.strip()
    if re.fullmatch(r'[A-Za-z0-9_-]{11}', s):
        return s
    m = _YT_ID.search(s)
    if not m:
        raise ValueError(f'Nie rozpoznaję linku YouTube: {url_or_id}')
    return m.group(1)


def work_dir(key: str) -> Path:
    d = CACHE / key
    d.mkdir(parents=True, exist_ok=True)
    return d


def _bin(name: str) -> str:
    venv_bin = Path(sys.executable).parent / name
    return str(venv_bin) if venv_bin.exists() else (shutil.which(name) or name)


def fetch_youtube(url_or_id: str) -> Path:
    vid = video_id(url_or_id)
    d = work_dir(vid)
    out = d / 'audio.wav'
    if out.exists():
        return out
    cmd = [_bin('yt-dlp'), '-q', '--no-warnings', '--no-playlist', '-f', 'bestaudio/best',
           '--remote-components', 'ejs:github',
           '-x', '--audio-format', 'wav',
           '--postprocessor-args', 'ExtractAudio:-ac 1 -ar 44100',
           '-o', str(d / 'audio.%(ext)s'), f'https://www.youtube.com/watch?v={vid}']
    r = subprocess.run(cmd, capture_output=True, text=True)
    if r.returncode != 0 or not out.exists():
        raise RuntimeError(f'yt-dlp nie pobrał {vid}: {r.stderr.strip()[-500:]}')
    return out


def local_audio(path: str) -> Path:
    """Copies/converts a local audio file into the cache (key = file stem)."""
    src = Path(path).expanduser().resolve()
    key = 'file_' + re.sub(r'[^A-Za-z0-9_-]+', '_', src.stem)[:60]
    d = work_dir(key)
    out = d / 'audio.wav'
    if not out.exists():
        r = subprocess.run([_bin('ffmpeg'), '-y', '-loglevel', 'error', '-i', str(src), '-ac', '1', '-ar', '44100', str(out)],
                           capture_output=True, text=True)
        if r.returncode != 0:
            raise RuntimeError(f'ffmpeg: {r.stderr.strip()[-500:]}')
    return out


ROFORMER = 'vocals_mel_band_roformer.ckpt'


def separator_exe() -> str | None:
    """audio-separator lives in its own venv (.venv-sep): it needs numpy 2, ChordMini needs numpy 1."""
    own = ROOT / '.venv-sep' / 'bin' / 'audio-separator'
    return str(own) if own.exists() else shutil.which('audio-separator')


def separate(audio: Path, separator: str = 'htdemucs') -> tuple[Path, Path]:
    """Returns (vocals.wav, no_vocals.wav). htdemucs = Demucs; roformer = Mel-Band RoFormer (Kimberley Jensen)
    through `audio-separator` — falls back to Demucs when it is not installed."""
    if separator == 'roformer' and separator_exe():
        return _separate_roformer(audio)
    d = audio.parent
    voc, acc = d / 'vocals.wav', d / 'no_vocals.wav'
    if voc.exists() and acc.exists():
        return voc, acc
    import torch
    device = 'mps' if torch.backends.mps.is_available() else 'cpu'
    cmd = [sys.executable, '-m', 'demucs', '--two-stems', 'vocals', '-n', 'htdemucs', '-d', device,
           '-o', str(d / 'sep'), str(audio)]
    r = subprocess.run(cmd, capture_output=True, text=True)
    sep = d / 'sep' / 'htdemucs' / audio.stem
    if r.returncode != 0 or not (sep / 'vocals.wav').exists():
        raise RuntimeError(f'demucs: {r.stderr.strip()[-800:]}')
    (sep / 'vocals.wav').rename(voc)
    (sep / 'no_vocals.wav').rename(acc)
    shutil.rmtree(d / 'sep', ignore_errors=True)
    return voc, acc


def _separate_roformer(audio: Path) -> tuple[Path, Path]:
    d = audio.parent / 'rof'
    voc, acc = d / 'vocals.wav', d / 'no_vocals.wav'
    if voc.exists() and acc.exists():
        return voc, acc
    d.mkdir(exist_ok=True)
    r = subprocess.run([separator_exe(), str(audio), '-m', ROFORMER, '--output_dir', str(d), '--output_format', 'WAV',
                        '--model_file_dir', str(CACHE / 'models')], capture_output=True, text=True)
    for f in d.glob('*_(vocals)_*.wav'):
        f.rename(voc)
    for f in d.glob('*_(other)_*.wav'):
        f.rename(acc)
    if not voc.exists():
        raise RuntimeError(f'audio-separator: {r.stderr.strip()[-500:]}')
    return voc, acc

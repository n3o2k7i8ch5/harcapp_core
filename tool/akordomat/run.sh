#!/usr/bin/env bash
# akordomat: chwyty do piosenki z nagrania YouTube. Pierwsze uruchomienie stawia środowisko.
set -euo pipefail
TOOL="$(cd "$(dirname "$0")" && pwd)"
cd "$TOOL"
if [ ! -x .venv/bin/python ]; then
  command -v uv >/dev/null || { echo "Potrzebny uv (https://docs.astral.sh/uv/)"; exit 1; }
  command -v ffmpeg >/dev/null || { echo "Potrzebny ffmpeg (brew install ffmpeg)"; exit 1; }
  command -v deno >/dev/null || echo "Uwaga: bez deno (brew install deno) yt-dlp może nie pobrać części filmów"
  uv venv -q -p 3.12 .venv
  uv pip install -q -p .venv/bin/python -r pyproject.toml
fi
if [ ! -x .venv-sep/bin/audio-separator ] && [ ! -e .venv-sep/.failed ]; then   # RoFormer vocal separation (numpy 2)
  uv venv -q -p 3.12 .venv-sep && uv pip install -q -p .venv-sep/bin/python "audio-separator[cpu]" audioread \
    || { echo "Uwaga: audio-separator się nie zainstalował — wokal z Demucsa"; touch .venv-sep/.failed; }
fi
if [ ! -d vendor/ChordMini/checkpoints ]; then   # chord models (MIT), pinned
  git clone -q https://github.com/ptnghia-j/ChordMini vendor/ChordMini
  git -C vendor/ChordMini checkout -q aa6e3a8d7b017f082fd2aaff9329d5c26af49c03
fi
export PYTHONWARNINGS=ignore TQDM_DISABLE=1 PYTHONPATH="$TOOL"
cd "${AKORDOMAT_CWD:-$OLDPWD}"
exec "$TOOL/.venv/bin/python" -m akordomat.cli "$@"

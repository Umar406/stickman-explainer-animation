#!/usr/bin/env bash
# One-time voice setup for stickman-explainer. Safe to run again.
# Makes a Python 3.12 environment with Kokoro (free AI narrator) and faster-whisper (word timings).
#   bash setup_voice.sh                 Kokoro + Whisper (about 2 GB with the models, 5-15 min)
#   bash setup_voice.sh --whisper-only  only Whisper, if you record your own voice
# Python for narrate.py / align.py afterwards: ~/.cache/stickman-explainer/venv/bin/python
set -euo pipefail
CACHE="${STICK_CACHE:-$HOME/.cache/stickman-explainer}"
VENV="$CACHE/venv"
KOKORO=1; [[ "${1:-}" == "--whisper-only" ]] && KOKORO=0
mkdir -p "$CACHE"

need() { command -v "$1" >/dev/null 2>&1 || { echo "MISSING: $1. $2"; exit 1; }; }
need ffmpeg "Install it: macOS 'brew install ffmpeg', Windows 'winget install ffmpeg', Linux 'sudo apt install ffmpeg'."
if ! command -v uv >/dev/null 2>&1; then
  echo "Installing uv (Python manager)..."
  curl -LsSf https://astral.sh/uv/install.sh | sh
  export PATH="$HOME/.local/bin:$PATH"
fi

[[ -x "$VENV/bin/python" ]] || uv venv --python 3.12 "$VENV"
PKGS="numpy soundfile faster-whisper"
# Pinned: torch 2.16 dropped torch.jit.script, which Kokoro needs (2.9.1 is tested)
[[ $KOKORO == 1 ]] && PKGS="$PKGS kokoro torch<2.10"
uv pip install --python "$VENV/bin/python" $PKGS
# Kokoro's English phonemizer needs this spaCy model; it can't download it by itself inside a uv env
[[ $KOKORO == 1 ]] && uv pip install --python "$VENV/bin/python" \
  "en_core_web_sm @ https://github.com/explosion/spacy-models/releases/download/en_core_web_sm-3.8.0/en_core_web_sm-3.8.0-py3-none-any.whl"

"$VENV/bin/python" - <<'EOF'
import faster_whisper; print("whisper OK")
try:
    import kokoro; print("kokoro OK")
except ImportError:
    print("kokoro skipped (own recording)")
EOF
echo
echo "Voice setup done. Python: $VENV/bin/python"

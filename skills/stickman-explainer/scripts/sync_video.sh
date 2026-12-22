#!/usr/bin/env bash
# Wire a narrated video into the Remotion project. Run again after every re-narration or cue change.
#   sync_video.sh <remotion_dir> <project_dir> <name>
# Needs <project_dir>/voice/{chapters.json,words.json,narration_vXX.wav} (narrate.py, then align.py).
# Creates src/<name>/ and src/index_<name>.ts once (your scene code is never overwritten) and refreshes
# chapters.json, words.json, cues.json and public/stick/narration.wav every time.
set -euo pipefail
[ $# -ge 3 ] || { sed -n 2,6p "$0"; exit 1; }
R=$(cd "$1" && pwd); P=$(cd "$2" && pwd); N=$3
T="$(cd "$(dirname "$0")/../templates" && pwd)"
[[ "$N" =~ ^[A-Za-z][A-Za-z0-9_-]*$ ]] || { echo "STOP: name must be letters, digits, - or _"; exit 1; }
[ "$N" != stick ] || { echo "STOP: src/stick is the demo; pick another name"; exit 1; }
NARR=$(ls "$P"/voice/narration_v*.wav 2>/dev/null | sort | tail -1 || true)
[ -n "$NARR" ] || { echo "STOP: no voice/narration_vXX.wav in $P (run narrate.py)"; exit 1; }
for f in chapters.json words.json; do [ -f "$P/voice/$f" ] || { echo "STOP: no voice/$f in $P (run narrate.py, then align.py)"; exit 1; }; done
[ -f "$P/cues.json" ] || echo '[]' > "$P/cues.json"
mkdir -p "$R/src/$N" "$R/public/stick"
for f in StickKit.tsx LongForm.tsx; do [ -f "$R/src/$N/$f" ] || cp "$T/$f" "$R/src/$N/$f"; done
[ -f "$R/src/index_$N.ts" ] || printf 'import { registerRoot } from "remotion";\nimport { RootLong } from "./%s/LongForm";\nregisterRoot(RootLong);\n' "$N" > "$R/src/index_$N.ts"
cp "$P/voice/chapters.json" "$P/voice/words.json" "$P/cues.json" "$R/src/$N/"
cp "$NARR" "$R/public/stick/narration.wav"
for f in "$T"/sfx/*.wav; do [ -f "$R/public/stick/$(basename "$f")" ] || cp "$f" "$R/public/stick/"; done
echo "ready: src/$N, entry src/index_$N.ts"

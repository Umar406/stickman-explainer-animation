#!/usr/bin/env bash
# One-command setup for stickman-explainer. Safe to run again (skips what is already there).
#
#   bash install.sh                         everything, Remotion project in ./stickman-video
#   bash install.sh --project ~/my-video    use (or create) this Remotion project folder
#   bash install.sh --whisper-only          you record your own voice: skip the AI narrator (Kokoro)
#   bash install.sh --no-voice              skip voice tools entirely (no narration, no word timing)
#   bash install.sh --force                 overwrite the kit files already copied into the project
#
# What it does:
#   1. checks Node 18+ and ffmpeg (installs ffmpeg with Homebrew on macOS if it is missing)
#   2. voice: Python 3.12 env with Kokoro (free AI narrator) + faster-whisper (word timings), and downloads
#      both models now so the first video doesn't wait (about 2 GB, 5-15 min the first time)
#   3. video: creates a Remotion project (or adds to yours): remotion, google-fonts, playwright-core,
#      the kit in src/stick/, demo assets in public/stick/, and Remotion's headless Chrome
#   4. checks it all: a voice sample, and one rendered still of the demo
# Windows: run it in Git Bash or WSL.
set -euo pipefail
export PYTHONWARNINGS=ignore HF_HUB_DISABLE_PROGRESS_BARS=1

HERE="$(cd "$(dirname "$0")" && pwd)"
SKILL="$(cd "$HERE/.." && pwd)"
CACHE="${STICK_CACHE:-$HOME/.cache/stickman-explainer}"
PROJECT="$PWD/stickman-video"; VOICE=full; FORCE=0
REMOTION_VERSION="${REMOTION_VERSION:-4.0.537}"   # tested with the kit
while [ $# -gt 0 ]; do
  case $1 in
    --project) PROJECT="$2"; shift 2;;
    --whisper-only) VOICE=whisper; shift;;
    --no-voice) VOICE=none; shift;;
    --force) FORCE=1; shift;;
    -h|--help) sed -n 2,18p "$0"; exit 0;;
    *) echo "unknown option $1"; exit 1;;
  esac
done
mkdir -p "$PROJECT"; PROJECT="$(cd "$PROJECT" && pwd)"
step() { printf "\n== %s\n" "$1"; }
fail() { echo "STOP: $1"; exit 1; }

# ---------------------------------------------------------------- 1. system tools
step "1/4 checking Node and ffmpeg"
command -v node >/dev/null 2>&1 || fail "Node.js is missing. Install Node 20 or newer from https://nodejs.org and run this again."
NODE_MAJOR=$(node -p 'process.versions.node.split(".")[0]')
[ "$NODE_MAJOR" -ge 18 ] || fail "Node $NODE_MAJOR is too old. Install Node 20 or newer from https://nodejs.org."
echo "node $(node -v) ok"
if ! command -v ffmpeg >/dev/null 2>&1; then
  if command -v brew >/dev/null 2>&1; then echo "installing ffmpeg with Homebrew..."; brew install ffmpeg
  else fail "ffmpeg is missing. macOS: 'brew install ffmpeg' · Windows: 'winget install ffmpeg' · Linux: 'sudo apt install ffmpeg'. Then run this again."; fi
fi
echo "ffmpeg ok"

# ---------------------------------------------------------------- 2. voice
SPY="$CACHE/venv/bin/python"
if [ "$VOICE" != none ]; then
  step "2/4 voice tools (Kokoro narrator + Whisper word timing)"
  if [ "$VOICE" = whisper ]; then bash "$HERE/setup_voice.sh" --whisper-only; else bash "$HERE/setup_voice.sh"; fi
  echo "downloading the models once (Whisper large-v3-turbo, plus Kokoro-82M if the AI narrator is on)..."
  WANT_KOKORO=$([ "$VOICE" = full ] && echo 1 || echo 0) "$SPY" - <<'EOF'
import os
from faster_whisper import WhisperModel
WhisperModel("large-v3-turbo", device="cpu", compute_type="int8")
print("whisper model ready")
if os.environ.get("WANT_KOKORO") == "1":
    from kokoro import KPipeline
    p = KPipeline(lang_code="a", repo_id="hexgrad/Kokoro-82M")
    for v in ["am_puck", "am_michael", "af_heart"]:
        for _ in p("Ready.", voice=v, speed=1.0, split_pattern=None):
            pass
    print("kokoro model + voices ready")
EOF
else
  step "2/4 voice tools skipped (--no-voice)"
fi

# ---------------------------------------------------------------- 3. Remotion project + kit
step "3/4 Remotion project in $PROJECT"
cd "$PROJECT"
if [ ! -f package.json ]; then
  echo "no package.json here: creating a fresh Remotion project"
  cat > package.json <<EOF
{
  "name": "stickman-video",
  "version": "1.0.0",
  "private": true,
  "scripts": {
    "dev": "remotion studio src/index.ts",
    "demo": "remotion render src/index.ts StickDemo out/stickman-demo.mp4 --codec=h264 --crf=18"
  }
}
EOF
  cat > tsconfig.json <<'EOF'
{
  "compilerOptions": {
    "target": "ES2018",
    "module": "Preserve",
    "moduleResolution": "Bundler",
    "jsx": "react-jsx",
    "strict": true,
    "noEmit": true,
    "lib": ["es2015", "dom"],
    "esModuleInterop": true,
    "resolveJsonModule": true,
    "skipLibCheck": true,
    "forceConsistentCasingInFileNames": true
  },
  "exclude": ["remotion.config.ts"]
}
EOF
  cat > remotion.config.ts <<'EOF'
import { Config } from "@remotion/cli/config";
Config.setVideoImageFormat("jpeg");
Config.setOverwriteOutput(true);
EOF
  mkdir -p src
  cat > src/index.ts <<'EOF'
import { registerRoot } from "remotion";
import { RootStick } from "./stick/RootStick";
registerRoot(RootStick);
EOF
  NEW=1
else
  NEW=0
  node -e 'const p=require("./package.json");const d={...p.dependencies,...p.devDependencies};process.exit(d.remotion?0:1)' \
    || fail "$PROJECT has a package.json but no Remotion. Use an empty folder or a Remotion project (--project <dir>)."
  REMOTION_VERSION=$(node -p 'const p=require("./package.json");({...p.dependencies,...p.devDependencies}).remotion.replace(/^[\^~]/,"")')
  echo "existing Remotion project (remotion $REMOTION_VERSION)"
fi

have() { node -e "const p=require('./package.json');process.exit(({...p.dependencies,...p.devDependencies})['$1']?0:1)"; }
DEPS=""
for d in remotion @remotion/cli @remotion/google-fonts; do have "$d" || DEPS="$DEPS $d@$REMOTION_VERSION"; done
have react || DEPS="$DEPS react@19 react-dom@19"
[ -n "$DEPS" ] && { echo "installing$DEPS"; npm install --no-fund --no-audit $DEPS; }
DEV=""
have playwright-core || DEV="$DEV playwright-core"
have typescript || DEV="$DEV typescript @types/react"
[ -n "$DEV" ] && { echo "installing (dev)$DEV"; npm install --no-fund --no-audit -D $DEV; }
[ -d node_modules ] || npm install --no-fund --no-audit

mkdir -p src/stick/demo-assets public/stick/docs public/stick/img out
for f in StickKit.tsx StickDemo.tsx RootStick.tsx; do
  if [ -f "src/stick/$f" ] && [ $FORCE = 0 ]; then echo "keep src/stick/$f (use --force to replace)"; else cp "$SKILL/templates/$f" "src/stick/$f"; fi
done
cp "$SKILL/templates/demo-assets/sample_report.boxes.json" src/stick/demo-assets/
cp "$SKILL/templates/demo-assets/sample_report.png" public/stick/
for f in "$SKILL"/templates/sfx/*.wav; do [ -f "public/stick/$(basename "$f")" ] || cp "$f" public/stick/; done
if [ $NEW = 0 ] && [ ! -f src/indexStick.ts ]; then
  printf 'import { registerRoot } from "remotion";\nimport { RootStick } from "./stick/RootStick";\nregisterRoot(RootStick);\n' > src/indexStick.ts
  echo "added src/indexStick.ts (your own src/index.ts is untouched)"
fi
ENTRY=$([ $NEW = 1 ] && echo src/index.ts || echo src/indexStick.ts)
echo "downloading Remotion's headless Chrome (once)..."
npx --yes remotion browser ensure >/dev/null

# ---------------------------------------------------------------- 4. checks
step "4/4 checking everything works"
npx remotion still "$ENTRY" StickDemo out/install-check.png --frame=200 --log=error
echo "rendered out/install-check.png"
if [ "$VOICE" = full ]; then
  mkdir -p "$PROJECT/voice"
  "$SPY" "$HERE/narrate.py" sample "Mortgage rates just crossed seven percent again. Here's why that matters." --voice am_puck --out "$PROJECT/voice" >/dev/null
  echo "voice sample: $PROJECT/voice/sample_am_puck.wav"
fi

mkdir -p "$CACHE"
cat > "$CACHE/install.json" <<EOF
{ "project": "$PROJECT", "entry": "$ENTRY", "python": "$SPY", "voice": "$VOICE", "remotion": "$REMOTION_VERSION", "skill": "$SKILL" }
EOF
cat <<EOF

All set.
  Remotion project : $PROJECT   (studio: cd "$PROJECT" && npx remotion studio $ENTRY)
  Kit              : src/stick/StickKit.tsx   demo: StickDemo
  Python (voice)   : $SPY
  Settings saved   : $CACHE/install.json
Now ask Claude: "make a stickman explainer about <your topic>, 10 minutes".
EOF

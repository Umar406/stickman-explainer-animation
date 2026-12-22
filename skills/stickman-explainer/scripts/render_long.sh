#!/bin/bash
# Render a long stickman video chapter by chapter (muted), join, then mix narration + SFX.
# A long render (10 min and up) in one go tends to crash Chrome; chapters also let you
# re-render only what changed.
#
# Usage:
#   render_long.sh <remotion_dir> <entry.ts> <project_dir> [--only ch03] [--scale 1] [--force] [--music bed.mp3] [--music-db -24]
#
# Run scripts/sync_video.sh first. <project_dir> must contain:
#   voice/chapters.json        from narrate.py (composition id = chapter id)
#   voice/narration_vXX.wav    the full voice track (the latest version is used)
#   cues.json                  [{"at":12.3,"src":"pop","vol":0.25}, ...]  (global seconds; src = file in public/stick/)
# Output: <project_dir>/render/<id>.mp4 per chapter, then <project_dir>/final_vXX.mp4 (never overwritten)
set -euo pipefail
RDIR=$1; ENTRY=$2; PDIR=$(cd "$3" && pwd); shift 3
ONLY=""; SCALE=1; FORCE=0; MUSIC=(); 
while [ $# -gt 0 ]; do case $1 in --only) ONLY=$2; shift 2;; --scale) SCALE=$2; shift 2;; --force) FORCE=1; shift;; --music) MUSIC+=(--music "$(cd "$(dirname "$2")" && pwd)/$(basename "$2")"); shift 2;; --music-db) MUSIC+=(--music-db "$2"); shift 2;; *) shift;; esac; done
HERE=$(cd "$(dirname "$0")" && pwd)
CHAPTERS="$PDIR/voice/chapters.json"
NARR=$(ls "$PDIR"/voice/narration_v*.wav 2>/dev/null | sort | tail -1 || true)
[ -f "$CHAPTERS" ] && [ -n "$NARR" ] || { echo "STOP: no voice/chapters.json or voice/narration_vXX.wav in $PDIR (run narrate.py first)"; exit 1; }
[ -f "$PDIR/cues.json" ] || echo '[]' > "$PDIR/cues.json"
mkdir -p "$PDIR/render"
cd "$RDIR"
BUNDLE="$PDIR/render/.bundle"
echo "== bundling"; npx remotion bundle "$ENTRY" --out-dir "$BUNDLE" --log=error >/dev/null
IDS=$(python3 -c "import json,sys;print(' '.join(c['id'] for c in json.load(open(sys.argv[1]))))" "$CHAPTERS")
for ID in $IDS; do
  [ -n "$ONLY" ] && [ "$ID" != "$ONLY" ] && continue
  OUT="$PDIR/render/$ID.mp4"
  if [ -f "$OUT" ] && [ $FORCE = 0 ] && [ -z "$ONLY" ]; then echo "== $ID exists, skip (use --force)"; continue; fi
  echo "== rendering $ID"
  npx remotion render "$BUNDLE" "$ID" "$OUT" --muted --codec=h264 --crf=16 --concurrency=4 --scale="$SCALE" --log=error
done
[ -n "$ONLY" ] && { echo "== rendered only $ONLY"; exit 0; }
echo "== joining"
V=1; while [ -e "$PDIR/final_v$(printf %02d $V).mp4" ]; do V=$((V+1)); done; FINAL="$PDIR/final_v$(printf %02d $V).mp4"   # never overwrite a final
: > "$PDIR/render/list.txt"
for ID in $IDS; do echo "file '$PDIR/render/$ID.mp4'" >> "$PDIR/render/list.txt"; done
ffmpeg -v error -y -f concat -safe 0 -i "$PDIR/render/list.txt" -c copy "$PDIR/render/video_muted.mp4"
DUR=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$PDIR/render/video_muted.mp4")
NDUR=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$NARR")
python3 -c "import sys; v,n=map(float,sys.argv[1:]); sys.exit(abs(v-n)>0.25 and f'STOP: video is {v:.2f}s but narration is {n:.2f}s. Run sync_video.sh, then render again with --force.')" "$DUR" "$NDUR"
echo "== mixing audio ($DUR s)"
python3 "$HERE/mix_audio.py" "$NARR" "$PDIR/cues.json" "$RDIR/public/stick" "$PDIR/render/audio.wav" "$DUR" ${MUSIC[@]+"${MUSIC[@]}"}
ffmpeg -v error -y -i "$PDIR/render/video_muted.mp4" -i "$PDIR/render/audio.wav" -map 0:v -map 1:a -c:v copy -c:a aac -b:a 256k "$FINAL"
echo "== done: $FINAL"

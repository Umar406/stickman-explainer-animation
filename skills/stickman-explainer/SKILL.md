---
name: stickman-explainer
description: Make stickman finance/economics explainer videos in Remotion, the popular "deadpan stick figure + real documents + doodles" YouTube style. A big-headed stick-figure narrator on a clean white page, flat doodle props with thick black outlines that pop in on each word, googly-eyed institutions, real source screenshots (central-bank pages, research papers, data tables, news) with an animated highlighter, red hand-drawn arrows, boxes and callouts, definition cards, sponsor segment with a progress bar, hard cuts every ~2.5 s. Covers research with on-screen sources, a proven script structure, free AI narration (or your own voice), word-synced timing, page screenshots with exact highlight boxes, and 10-15+ minute renders. Use when the user says "stickman explainer", "stick figure finance video", "doodle finance explainer", "explain the economy with stick figures", or asks for this look.
---

# Stickman finance explainer

You build every frame in Remotion code with `templates/StickKit.tsx`. Read `references/style-guide.md`
first: it is the measured spec (pacing, palette, beat types, motion, structure). Read
`references/script-template.md` before writing the script.

The style in one line: a deadpan stick figure walks the viewer through **real documents**, highlighting
the sentence that proves each claim, and cuts to **cute flat doodles** that make every number concrete.

## Setup (first use only)

If `~/.cache/stickman-explainer/install.json` does not exist, run the installer before anything else, in the
background (5-15 min the first time, ~2 GB):
```
bash <skill>/scripts/install.sh --project <folder for the video project>
```
It checks Node and ffmpeg (installs ffmpeg with Homebrew on macOS), builds the voice environment (Kokoro + Whisper)
and downloads both models, creates or extends a Remotion project with the kit, demo assets, playwright-core and
Remotion's headless Chrome, then renders a test still and a voice sample. Use `--whisper-only` if the user records
their own voice, `--no-voice` for none. Ask Step 0 while it runs. `install.json` holds the project path,
entry file and Python path for every later step. If it stops with STOP:, show the user that line (it says what to install).

## Step 0: Intake (ALWAYS ask first)

Ask with AskUserQuestion; skip what the user already said.

**Call 1**
1. **Topic** (plain text if not given) and any angle, sources or numbers they already have.
2. **Length**: 60 s clip · 5 min · 10 min · 15 min · custom. (The reference style is 13-16 min, 16:9.)
3. **Voice**:
   - **Free AI narrator (Kokoro)**, runs locally. Suggest `am_puck` (light, upbeat US male, closest to the
     style) or `am_michael` (deeper). Speed 1.15-1.2 to get near the style's fast pace.
   - **Own recording** or **own voice clone**: they bring one WAV per chapter (or one file).
4. **Narrator look** - so the video is theirs, not a copy: hair (spiky / short / curly / long / bun / bald),
   hair colour, skin tone, glasses yes/no, two letters for the laptop lid (their initials).

**Call 2**
5. **Sponsor segment**: none · yes (ask for sponsor name, offer, link, and the 3 talking points).
6. **Music bed**: none · their own track (file path; they must have the rights). Mixed ~24 dB under the voice.
7. **Sound effects**: light (a pop on big reveals, a whoosh on throws) · none.
8. **Supporters for the end screen** (optional list of names) and the channel name.

Save to `<project>/stick.config.json`:
```json
{ "topic": "...", "lengthSec": 600, "voice": "kokoro:am_puck", "speed": 1.15,
  "narrator": { "hair": "curly", "hairColor": "#3B2A1E", "skin": "#F8D3B4", "glasses": false, "mark": "AB" },
  "sponsor": null, "music": null, "sfx": "light", "channel": "...", "supporters": [] }
```

## Step 1: Research, sources, script

1. **Research for real.** Every number on screen must come from a source you will SHOW. Prefer primary
   sources: central-bank releases, government statistics (FRED, BLS, FDIC), research papers, company filings,
   then major news. At least two sources for every key claim. Check dates: use the newest data.
2. Write `<project>/sources.md`: for each claim, the URL and the **exact sentence or table row** to highlight.
3. Write the script with `references/script-template.md` (~200 words/min with a human voice,
   ~175 with Kokoro at 1.15). Structure: cold open with 3 numbers + a joke + the twist question →
   plain-English setup with definitions → evidence run → contradiction → sponsor read at ~2:30-4:00 (if any)
   → deep dive with a running gag → stakes → callback ending.
4. Split into chapters of 60-120 s. Show the script + chapter list. **Wait for approval.**

## Step 2: Voice and word times

`$SPY` = `~/.cache/stickman-explainer/venv/bin/python` (made by install.sh). Read `references/narration.md`
for voices, speed and how to write text a TTS reads well.

1. Save the narration as it should be spoken, one file per chapter: `<project>/voice/ch01.txt`, `ch02.txt` …
   Numbers spelled the way they're said ("three point one percent").
2. Kokoro: `$SPY scripts/narrate.py <project>/voice --voice am_puck --speed 1.15` (samples first with
   `narrate.py sample "line" --voice am_puck --out <project>/voice` if they want to compare).
   Own recording: save `voice/chNN_v01.wav`, then `narrate.py <project>/voice --join`.
3. `$SPY scripts/align.py <project>/voice` → `voice/words.json`. Fix real misreads by editing the text and
   re-narrating that chapter (`--only ch03`).
4. Every `at` in the code comes from words.json. Never guess times.

## Step 3: Source screenshots with exact highlight boxes

For each row of `sources.md`:
```
node scripts/shoot_page.mjs "<url>" public/stick/docs/<name>.png --find "exact sentence to highlight" --scroll-to "exact sentence" [--full]
```
(run it from the Remotion project folder; install.sh already added playwright-core and Remotion's headless Chrome).
It writes `<name>.boxes.json` with one rect per text line, in PNG pixels. Use them as `hl` marks.

- Look at every screenshot (Read the PNG): no cookie banner, no paywall, text sharp, the right section.
- PDFs and charts that are images: screenshot them in Chrome, then measure rects on the PNG yourself
  (render a still with the marks and check they sit on the text).
- Never fake a document. If a source can't be captured, say so and use a different source.
- Real people's photos: use the official headshot from the source page with `PhotoCredit`.

## Step 4: Beat sheet

One beat ≈ 2.5 s ≈ 7 spoken words; a 10-min video has ~230 beats. Per chapter, write:

`start-word | type | picture | pop-ins (word → element) | marks | asset`

Types and target share: **N** narrator + doodles ~40 % · **D** document ~35 % · **G** doodle gag
(googly-eyed institution, bubble) ~10 % · **C** chart/table ~10 % · **I** insert (definition card,
news-card stack, reaction) ~5 %. Never two documents in a row without a narrator or gag beat between
every 3-4 document beats. Show the beat sheet for chapter 1 before building everything.

## Step 5: Build

For anything with a narration, wire the project up with:
```
bash scripts/sync_video.sh <remotion_dir> <project_dir> <name>
```
It makes `src/<name>/` (kit, `LongForm.tsx`, chapter and word times, cues) and the entry file `src/index_<name>.ts`.
Run it again after every re-narration or change to `<project>/cues.json`; it never touches your scene code.
Write one `ChNN.tsx` per chapter and register it in `SCENES` in `LongForm.tsx`. Short silent pieces: model on
`templates/StickDemo.tsx` + `RootStick.tsx`. Put assets in `public/stick/`.

Sound effects (in `public/stick/`, made for this kit, free to use): `pop`, `whoosh`, `click`, `thud`. List them in
`<project>/cues.json` as `{"at": 12.3, "src": "pop", "vol": 0.25}` (seconds in the full narration).

A chapter is just `<Beats end={...} beats={[{ at: at("word"), el: ... }, ...]} />`. Inside a beat:
- `Narrator` with the user's look from config (`hair`, `hairColor`, `skin`, `glasses`), a `mood` and
  `pose` that fit the line (skeptic for doubts, worried for risk, shocked for big numbers, smile for jokes,
  point at boards/documents, read for research, shrug for "who knows").
- Props in `Pop at={at("word") - beatStart}` - each lands on its word, one by one.
- Documents: `DocShot src imgW imgH focus marks` with `hl` marks from boxes.json timed to the words being
  read, `box`/`circle`/`arrow` on the key number, `text` for the red callout; add `Peek` or doodles on top.
- Institutions: `Bank eyes`, or `<Eyes />` on any sticker. Bubbles for their lines.
- Jargon: `DefinitionCard` (own design; never copy a site's branding).
- "Everyone is reporting this": 3-4 `NewsCard`s popping in, slightly overlapping.
- Sponsor: its own beats + `SponsorBar` (set `sponsor: [start, end]` on the chapter).
- End: `EndScreen` with channel name and supporters.
- Extra props: code first; otherwise generate with `references/doodle-prompts.md` and `scripts/cutout.py`.

Rules: white page only, no texture/grain/vignette, hard cuts only, one idea per beat, no sentences as
on-screen text (except highlighted text inside a real document).

## Step 6: Check, then render

1. **Contact sheet** per chapter: a still in the middle and at the end of every beat
   (`npx remotion still ... --frame=N --scale=0.5`), tiled. Check:
   - nothing overlaps unintentionally (props on highlighted text, bubbles on faces, callouts on numbers),
   - nothing cut by the frame edge, the narrator never cut at the neck,
   - every highlight sits exactly on its text, every pop-in lands on its word,
   - pacing: no beat longer than ~5 s without a new element.
2. Fix and check again. Then a **540p draft** (`--scale=0.5`) for the user. Final only after approval.
3. Render: `scripts/render_long.sh <remotion_dir> src/index_<name>.ts <project_dir> [--music bed.mp3]`
   → `<project>/final_vXX.mp4`
   (muted chapters → joined → narration + SFX + ducked music at -14 LUFS). Short pieces:
   `npx remotion render <entry> <Comp> out.mp4 --codec=h264 --crf=16` then
   `python3 scripts/mix_audio.py voice/narration_vXX.wav cues.json public/stick mix.wav [--music bed.mp3]` and mux.
4. Never overwrite a render; give each version a new name.

## Files

| File | What |
|---|---|
| `references/style-guide.md` | the measured spec: pacing, palette, beat types, narrator, type, motion, structure |
| `references/script-template.md` | script skeleton, voice rules, beat-sheet format |
| `references/doodle-prompts.md` | image-model prompts for extra doodles in the same style |
| `templates/StickKit.tsx` | narrator (10 moods, 9 poses, 6 hair styles, glasses, blink), Peek, DeskShot, 20 props, Eyes, Beats, Pop, Fling, Push, HandText, Chalkboard, Whiteboard, Bubble, TrendArrow, PenArrow, RedBox, RedCircle, DocShot + marks, NewsCard, DefinitionCard, ReactionCard, SponsorBar, EndScreen, PhotoCredit, Sticker |
| `templates/StickDemo.tsx` · `RootStick.tsx` | 15 s worked demo (6 beat types) + extras; assets in `templates/demo-assets/` → copy to `public/stick/` |
| `templates/LongForm.tsx` | chapter skeleton for 3 min and up |
| `scripts/shoot_page.mjs` | screenshot a web page + exact pixel boxes of phrases to highlight |
| `scripts/install.sh` | one-command setup: tools, voice models, Remotion project + kit, self-test |
| `references/narration.md` | voices, speed, TTS-friendly writing, own recording, checking takes |
| `scripts/setup_voice.sh` · `narrate.py` · `align.py` | Kokoro + Whisper env (called by install.sh), narration, word timings |
| `scripts/sync_video.sh` | creates `src/<name>/` + entry file and refreshes chapter/word times and cues |
| `templates/sfx/` | pop, whoosh, click, thud |
| `scripts/render_long.sh` · `mix_audio.py` | chapter renders + final mix (SFX, ducked music bed, -14 LUFS) |
| `scripts/cutout.py` | white-background doodles → transparent stickers |

# Stickman Explainer: stick-figure finance videos with Claude Code

**Make stickman finance and economics explainer videos with Claude Code and [Remotion](https://remotion.dev): free and open source.**
A big-headed stick-figure narrator on a clean white page, flat doodle props that pop in on every word,
googly-eyed banks and institutions, and **real source documents** with an animated highlighter and red
hand-drawn arrows, so every claim in the video is backed by a receipt on screen.

![Stickman finance explainer made with Claude Code: stick-figure narrator, chalkboard, doodle props, highlighted source document, googly-eyed bank](assets/demo.gif)

[Watch the 15-second demo in full quality (MP4)](examples/stickman-demo-15s-1080p.mp4)

## What the style is (measured, not guessed)

The kit was built by analysing ~44 minutes of popular videos in this genre frame by frame:

- a new picture every **2.4-2.6 s** (median), hard cuts only, 20-34 changes in the first minute
- narration at **~200 words per minute**, tight-cut pauses, quiet music bed ~20 dB under the voice
- ~40 % narrator + doodles, ~35 % real documents with highlights, ~10 % doodle gags, ~10 % charts, ~5 % inserts
- pure white page, thick black outlines, flat muted fills, red marks, yellow/green/cyan highlighter

The full spec is in [`skills/stickman-explainer/references/style-guide.md`](skills/stickman-explainer/references/style-guide.md).

## How it works

Claude asks for your topic, length, voice, how your narrator should look (hair, colour, glasses, your
initials on the laptop), an optional sponsor segment, music and end-screen names. Then it:

1. researches the topic and keeps a `sources.md` with the exact sentence to highlight for every claim,
2. writes the script with a proven structure (cold open with 3 numbers + a joke + a twist, definitions,
   evidence, the contradiction, sponsor slot, deep dive, callback ending) and waits for your OK,
3. narrates it with a free local AI voice (or uses your own recording) and times every word,
4. screenshots each source page and finds the **exact pixel boxes** of the sentences to highlight,
5. plans ~7 spoken words per beat and builds every beat in code,
6. checks still frames for overlaps, shows you a draft, then renders the final with a -14 LUFS mix.

## The kit (`templates/StickKit.tsx`)

| Group | Pieces |
|---|---|
| Narrator | 10 moods, 9 poses (point with stick, read, shrug, raise, think, cheer, phone...), 6 hair styles, glasses, blink, full / bust / head crop, `Peek` from a corner, `DeskShot` at a laptop |
| Doodle props | house, tower, bank (with googly eyes), bill, money bag, gold bar, % coin, LOAN/DEBT doc, briefcase, price tag, newspaper, ball and chain, pie, chalkboard, whiteboard, speech bubble, `Eyes` for anything |
| Documents | `DocShot`: real screenshot, slow push-in, highlighter wipes, red box, red circle, red arrow, red handwritten callout, all glued to the text |
| Marks + text | `TrendArrow` (zigzag up/down), `PenArrow`, `RedBox`, `RedCircle`, `HandText` (writes on) |
| Cards | `DefinitionCard`, `NewsCard` stack, `ReactionCard`, `PhotoCredit`, `SponsorBar`, `EndScreen` |
| Timing | `Beats` (hard cuts), `Pop`, `Fling`, `Push`, word-time helper `makeAt` |

## Install

**1. Add the plugin** (in Claude Code):
```
/plugin marketplace add mrgoraya/stickman-explainer
/plugin install stickman-explainer@think-with-mr-stickman
```

**2. Install everything it needs, with one command.** Claude runs this for you the first time you ask for a video,
or run it yourself (macOS / Linux; Windows: Git Bash or WSL):
```
bash ~/.claude/plugins/marketplaces/think-with-mr-stickman/skills/stickman-explainer/scripts/install.sh --project ~/stickman-video
```
It:
- checks **Node 20+** and **ffmpeg** (installs ffmpeg with Homebrew on macOS if missing),
- installs **uv** and a private Python 3.12 environment with **Kokoro** (free AI narrator) and **faster-whisper**
  (word timings), and downloads both models once (~2 GB, 5-15 min),
- creates a **Remotion** project (or adds to yours) with the kit, demo assets, `playwright-core` and Remotion's
  headless Chrome,
- renders a test frame and a voice sample so you know it all works.

Options: `--whisper-only` (you record your own voice) · `--no-voice` · `--force` (refresh the kit files).
Only Node and ffmpeg can't be installed automatically everywhere; the script tells you exactly what to do.

**3. Ask Claude:** "make a stickman explainer about why rents keep rising, 10 minutes".

Preview the demo any time: `cd ~/stickman-video && npx remotion studio src/index.ts`.

## Voices

Free and local (Kokoro): `am_puck` (default, closest to the casual explainer read), `am_michael`, `am_fenrir`,
`af_heart`, `af_bella`, `bm_george`, `bm_fable`, `bf_emma`. Claude can make a short sample of each before you pick.
Or record yourself (closest to the real style), or use your own voice clone.
See [`references/narration.md`](skills/stickman-explainer/references/narration.md).

## Make it yours

The style is a genre, not a channel. Give your narrator your own look and keep your own branding:
don't copy another creator's character, name, logo or end screen. Only use screenshots of sources you
cite, footage you have rights to, and music you are licensed to use.

## License

MIT. Made by [Meta Sync Technologies].

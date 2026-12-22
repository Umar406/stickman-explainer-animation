/**
 * Long-form skeleton (the reference videos are 13-16 min). One narration track split into CHAPTERS of 1-2 min.
 * Each chapter is its own <Composition id="ch01"> so it can be previewed, approved and rendered alone
 * (scripts/render_long.sh), plus "Full" for scrubbing the whole film in the studio.
 *
 *  - chapters.json = the single source of chapter start/end seconds (from narrate.py, or written by hand).
 *  - Inside a chapter, time is LOCAL (0 = chapter start): use at("word") from atIn(ch).
 *  - Every chapter is a list of Beats (hard cuts, ~2.5 s each). Write one ChNN.tsx per chapter.
 *  - cues.json (global seconds) holds SFX; chapter renders are muted, mix_audio.py builds the final track.
 */
import React from "react";
import { AbsoluteFill, Audio, Composition, Sequence, staticFile } from "remotion";
import { Beats, C, HAND, Narrator, Place, SponsorBar } from "./StickKit";
import chapters from "./chapters.json";
import words from "./words.json";
import cues from "./cues.json";

export const FPS = 30;
type Chapter = { id: string; start: number; end: number; title?: string; sponsor?: [number, number] };
// narrate.py leaves a short silence between chapters. Each chapter holds its last picture until the next one
// starts, so the joined chapter renders stay exactly as long as the narration.
const CH = (chapters as Chapter[]).map((c, i, all) => ({ ...c, end: all[i + 1]?.start ?? c.end }));
const W = words as { w: string; s: number; e: number }[];

/** Local time (s) of the nth `word` spoken at/after global time `after`, relative to the chapter start. */
export const atIn = (ch: Chapter) => (word: string, after = ch.start, nth = 0) => {
  const norm = (s: string) => s.toLowerCase().replace(/[^a-z0-9%$']/g, "");
  let n = 0;
  for (const x of W) if (x.s >= after - 0.05 && norm(x.w) === norm(word) && n++ === nth) return x.s - ch.start;
  throw new Error(`word "${word}" not found after ${after}s in ${ch.id}`);
};

// ---- chapter scenes: one file per chapter in real projects (Ch01.tsx …) ----
const Placeholder: React.FC<{ ch: Chapter }> = ({ ch }) => (
  <Beats
    end={ch.end - ch.start}
    beats={[{ at: 0, el: <><Place x={500} y={560} w={520}><Narrator mood="smile" pose="point" w={520} /></Place><Place x={1250} y={500}><div style={{ fontFamily: HAND, fontSize: 90 }}>{ch.title ?? ch.id}</div></Place></> }]}
  />
);
const SCENES: Record<string, React.FC<{ ch: Chapter }>> = {
  // ch01: Ch01, ch02: Ch02, ...
};

const ChapterComp: React.FC<{ ch: Chapter }> = ({ ch }) => {
  const Scene = SCENES[ch.id] ?? Placeholder;
  return (
    <AbsoluteFill style={{ background: C.page }}>
      <Scene ch={ch} />
      {ch.sponsor && <SponsorBar start={ch.sponsor[0] - ch.start} end={ch.sponsor[1] - ch.start} />}
    </AbsoluteFill>
  );
};

const f = (s: number) => Math.round(s * FPS);

const Full: React.FC = () => (
  <AbsoluteFill>
    {CH.map((ch) => (
      <Sequence key={ch.id} from={f(ch.start)} durationInFrames={f(ch.end) - f(ch.start)}>
        <ChapterComp ch={ch} />
      </Sequence>
    ))}
    <Audio src={staticFile("stick/narration.wav")} />
    {(cues as { at: number; src: string; vol?: number }[]).map((c, i) => (
      <Sequence key={i} from={f(c.at)} durationInFrames={f(3)}>
        <Audio src={staticFile(`stick/${c.src}.wav`)} volume={c.vol ?? 0.25} />
      </Sequence>
    ))}
  </AbsoluteFill>
);

export const RootLong: React.FC = () => (
  <>
    <Composition id="Full" component={Full} durationInFrames={f(CH[CH.length - 1].end)} fps={FPS} width={1920} height={1080} />
    {CH.map((ch) => (
      <Composition key={ch.id} id={ch.id} component={() => <ChapterComp ch={ch} />} durationInFrames={f(ch.end) - f(ch.start)} fps={FPS} width={1920} height={1080} />
    ))}
  </>
);

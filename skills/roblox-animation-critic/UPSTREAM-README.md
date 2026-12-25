# rxz Animation Critic

A Claude Code skill that reviews a Roblox animation **frame by frame**, names the
faults with numbers, fixes the keyframes and curves, and re-reviews until the
clip passes. It is the review half of the animation pipeline.

Free. No signup, no key, no upsell.

## The loop

```
review the spec + render  ->  look at the contact sheet  ->  fix the spec
        ^                                                      |
        |                                                      v
        +-----------  re-render, re-review, until PASS  <--------
```

The critic measures what can be counted: timing, joint travel, silhouette,
contact, pops. It does not decide whether the kick is the right move. That is
the artist's call, and the sheet is the evidence.

## What it catches

| Category | Examples |
|---|---|
| **Stiff movement** | the torso holds while the leg travels 106°; the head axis moves 0.6 px over 10 frames while the silhouette grows 135 px; the support leg is a straight pole |
| **Awkward pose** | both arms hang at the contact; a knee bends the wrong way; a foot is through the floor or slides 0.25 studs; the mass is outside the feet |
| **Bad timing** | every segment is linear; the keys are a metronome; the contact is at 92% of the clip and the guard is 2 frames later |
| **Unnatural transitions** | a joint moves 40°+ in one frame; the last key is a teleport; the loop seam is 34°; the silhouette pops between two frames |
| **Not a clip** | a two-key strike, a one-frame render, a still sequence, a 0.05 s clip — rejected as critical, not passed as clean |

Every finding is a code, a time, a joint (or a frame) and a measurement. The
report has a table and a contact sheet with the head axis and the flagged
frames marked.

## Install

1. Install [Claude Code](https://claude.com/claude-code).
2. Unzip this folder anywhere.
3. macOS / Linux: `bash install.sh`.
   Windows: copy the `skills\roblox-animation-critic` folder into
   `%USERPROFILE%\.claude\skills\`.
   On any OS you can also copy `skills/roblox-animation-critic` into
   `~/.claude/skills/` yourself.
4. Restart Claude Code. Ask: *"use roblox-animation-critic to review this clip"*.

There is no `install.ps1`. Windows gets the copy line above.

## Quick start

```bash
py scripts/critic.py review clip.json --frames out/ --out review/
py scripts/fix.py clip.json --out clip.fixed.json
```

- `review` writes `review/report.md`, `review/review.json` and
  `review/critic_sheet.png`. It exits `0` only on `PASS`.
- `fix` writes a fixed spec and `critic-fix/fix.report.md`, prints the
  before/after score and every joint it touched, and keeps the original if the
  pass is worse.
- A frame folder or a video can be reviewed without a spec:
  `py scripts/critic.py review out/ --fps 30` or `... review take.mp4`.

Render the frames with the animation skill:

```bash
blender --background <rig>.blend --enable-autoexec \
  --python scripts/anim_render.py -- spec.json out/
```

Plain grey, fixed camera, full body, two angles. A busy avatar or a moving
camera makes the silhouette checks meaningless.

## What is in the box

| Path | What |
|---|---|
| `SKILL.md` | the loop, the four categories, the beat sheet, the refusal to lower a threshold |
| `scripts/critic.py` | review a spec, a `.rbxmx`, a frame folder or a video |
| `scripts/fix.py` | fix the spec, re-review, keep the best, write the changelog |
| `scripts/criticlib.py` | the core: matrix/slerp, R15 FK, the frame mask, the rules |
| `scripts/selftest.py` | the shipped examples, asserted; exit 0 only when all pass |
| `references/rubric.md` | every code, threshold, severity and score |
| `references/timing.md` | the five/six beats, contact window, easing traps |
| `references/poses.md` | guard, kick, support, torso and balance numbers |
| `references/frames.md` | how to render, mask, read the sheet and use video |
| `references/fixes.md` | the auto-fix and the manual fix for every code |
| `references/schemas.md` | the two specs, `.rbxmx`, frames, video and the bone map |
| `examples/` | the draft, the fixed roundhouse and the engine punch |

## Verified in this build

Run on this machine, on the real reel assets:

- **The draft** (`roundhouse - pass 1`, 0.8 s, 4 keys) with its 25-frame render:
  **0/100 NOT READY** — `STIFF_CORE` (2 of 3 core joints frozen for 0.33 s while
  the shin travels 106°), `STIFF_FRAMES` (head axis 0.6 px across f13–22 while
  the silhouette changes 135 px), `TIM_SNAP_BACK` (contact at 0.73 s, 2.0 frames
  and 144° to guard), `FRAME_POP` (f23, 17 px, IoU 0.54), plus `TIM_LINEAR`,
  `STIFF_SUPPORT` and `POSE_GUARD_DOWN`.
- **The fixed roundhouse** (0.8 s, 6 keys) with its 25-frame render:
  **100/100 PASS**.
- **The auto-fix on the draft (spec only)**: 35 → **100/100 PASS**, 0.8 → 1.00 s, a recovery
  key at 0.87 s, eases in/out/smooth, guard restored at the contact, support
  knee bent, torso lead added. The exported JSON reads back and passes.
- **The engine punch** (`CrossPunch`, 0.5 s): **100/100 PASS** as a spec, and
  **100/100 PASS** when read back from the `.rbxmx` that `anim.py build` wrote.
- **The run cycle**: **100/100 PASS** (locomotion is excluded from the metronome
  and knee checks on purpose).
- **The video path**: a 25-frame clip decoded through ffmpeg, reviewed, and the
  sheet written; a long clip keeps the source frame time after sampling.
- **The degenerate gate**: a two-key strike (34/100 NOT READY), a one-frame
  render (78/100 REVISE) and a 130-frame still (78/100 REVISE) are rejected,
  not passed.
- **The guards**: the fixer does not rewrite a passing spec, refuses a `.rbxmx`
  (read-only), and reports a frames+spec baseline separately from the spec-only
  after score.
- **The selftest**: 19 checks, all pass (`py scripts/selftest.py`; the frame
  cases need Pillow).

Not checked in this build:

- The auto-fixed draft was **not re-rendered**; no Blender pass was run here.
  The fixed spec passes the data checks; the render is the next step.
- No `.rbxmx` was played in Studio from this machine.
- The frame checks assume one character, a plain background and a fixed camera.
  A gameplay capture with a moving camera is a hint, not a gate.

The build's selftest is not a formality: `node tools/build.mjs` runs it first
and refuses to write a zip if any example fails.

## What it needs

- **Always:** Python 3.11+ and Claude Code.
- **Frames:** Pillow (`py -m pip install pillow`). Spec-only review needs no
  third-party package.
- **Video:** `ffmpeg` on PATH.
- **Rendering:** Blender 3.6+ through the animation skill. The critic itself
  never launches Blender.
- **Roblox Studio** only for the last mile, after the clip passes.

## What it does not do

It does not know the action was the right action, and it does not judge appeal,
style, camera work, weapon grip or in-game blending. A 100/100 clip can still
be boring. The score is a floor, not a verdict. The critic's job is to keep you
honest about the parts that can be counted.

## Licence

See `LICENSE.txt`. Free to use and change, not for resale; keep the file with
any copy you pass on.

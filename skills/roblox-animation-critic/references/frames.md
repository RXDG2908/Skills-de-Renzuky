# Frames — how to render, measure and look

The spec tells you what the keys do. The frames tell you what the viewer sees.
The critic needs both to be useful, and the frames need to be shot for review,
not for a trailer.

## Render for the review

With the animation skill:

```bash
blender --background <rig>.blend --enable-autoexec \
  --python scripts/anim_render.py -- spec.json out/
```

| Setting | Value | Why |
|---|---|---|
| background | plain grey (`"plain": true`) | the mask needs a flat, uniform background |
| camera | fixed, full body | a camera move reads as body motion |
| frame | 900x760 or 720x720 | enough detail; the critic downsamples to 320 px |
| fps | 30 | the engine's rate |
| angles | at least two (`left`, `front`) | a right-leg kick is invisible from the left |
| extras | no captions, no title cards, no letterbox | every extra pixel is part of the mask |

The critic reviews **one folder at a time**. Run it on `left/`, then on
`front/`; if either fails, the clip fails. A pose can pass from one side and
read as a torso column from the other.

Do not review a gameplay capture with a moving camera and expect silhouette
numbers to mean anything. For a gameplay clip, use the spec-only timing checks
and look at the motion; the frame checks are for a controlled review render.

## The mask

By default the critic samples the four corners for the background colour and
masks every pixel that differs by more than 38 (sum of RGB). Three overrides:

```bash
--bg #727781     # the render's exact grey
--bg alpha       # PNG with a transparent background
--bg auto        # default
```

If the character has a dark outline that matches the background, or a shadow is
included, the bbox grows and the centroid drifts. Set `--bg` to the render's
actual backdrop. The review's `report.md` prints the mask size and the median
step; a median step of 0.0 with a moving pose means the mask is wrong.

A folder with fewer than 5 frames is a `FRAME_COUNT` critical, not a pass. A
whole folder that does not move is `STILL_CLIP`, also critical. A still image is
not a clip, however many copies of it the folder holds.

## The sheet

`critic_sheet.png` has one tile per frame (up to 36), in order:

- **green box** — the silhouette bbox;
- **yellow line** — the head axis (the centroid x of the top 22% of the bbox);
- **red border** — a frame named by a finding (stiffness, pop, pose);
- **`fNN 0.00s`** — the frame and time;
- **`!`** — the frame is in a finding.

Read the sheet in this order:

1. **The contact** — the frame the report names as the action peak. Is the
   striking limb clear of the torso? Is the guard still up? Is the support foot
   under the mass?
2. **The last frame** — does it return to the guard, or is it a half-pose the
   clip stopped on?
3. **The first frame** — does it match the last (if looping)? Is the guard
   readable?
4. **The red run** — the frames named by `STIFF_FRAMES` or `FRAME_POP`. Onion-
   skin two of them: which joint is still? The answer is usually the torso, the
   head, or the support leg.

The sheet is evidence, not a scoreboard. A tile that looks alive in the sheet
can still pop in motion; a pop in the sheet can be invisible at 30 fps. Watch
the clip, then use the sheet to find the frame.

## What each number means

| Number | What it is | A bad value looks like |
|---|---|---|
| `head 0.6 px, width 135 px` | the head axis range vs the silhouette width range over a run | the body is one block; only the leg moves |
| `17 px / IoU 0.54` | the centroid step and the overlap with the previous frame | the pose teleports in one frame |
| `median step 1.44 px` | the typical per-frame centroid move | compare a pop to this, not to zero |
| `8.2% of body height` | the pop step as a share of the character | >5% is a warning, >7% a critical |
| `34%` | the mask's bbox fill | a low fill can mean limbs merge with the body |

`STIFF_FRAMES` is the check that catches the "mannequin" look: the head axis
moves less than 1.2% of the frame width while the silhouette changes more than
12%. In the draft, the head moved 0.6 px over 10 frames while the silhouette
grew 135 px. That is the exact shape of a frozen body.

## Video

```bash
py scripts/critic.py review take.mp4 --fps 30 --out review/
```

The critic extracts frames with `ffmpeg` into a temp folder, reviews them, writes
the sheet, and deletes the temp folder. The same assumptions apply: one
character, fixed camera, plain background. A long video is sampled to at most
120 frames, but each finding keeps the **source** frame number and time
(`index / fps`), so `f_019` at 0.63 s really is the 20th frame, not the 20th
sample. A 2-frame pop can still be missed between samples; use the source clip
and the spec when it matters.

## If the frame review disagrees with the spec

The spec is the source of truth for timing; the frames are the source of truth
for silhouette. When they disagree, believe the frames for the pose and the spec
for the time, and find the render/spec mismatch:

- the render used a stale spec;
- the camera moved;
- the Action overwrote the pose (the animation skill's trap #1);
- the mask includes a shadow or a prop.

Fix the cause, not the threshold.

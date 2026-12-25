---
name: roblox-animation-critic
description: Review a Roblox animation frame by frame, find stiff movement, awkward poses, bad timing and unnatural transitions, then fix the keyframes and curves and re-review until it passes. Use when the user wants an animation critiqued, checked, QA'd or debugged — a punch, kick, emote, walk, run, idle, hit react or death — or says "does this animation look good", "why does my animation look stiff", "review this animation", "critic pass", "frame by frame", or wants a critic loop before importing to Roblox Studio. Works on Blender pose specs and renders, engine-native R15 specs, .rbxmx clips, frame folders and videos.
---

# The animation critic

> **The loop is the product: review → look → fix → re-review.** A clip is not
> done because a number passed. It is done when the sheet shows the contact,
> the body reacts, the ending lands, and the **new** render passes the same
> rules. The critic is the part that tells you where to look. You are the part
> that decides whether it is the right move.

This is the review half of the animation pipeline. It works with:

- the **Blender pose spec** (`keyframes` / `bones`) that `roblox-animation`'s
  `anim_render.py` renders;
- the **engine-native spec** (`keys` / `pose`) that `rxz Animation + Cutscenes`
  builds into a `KeyframeSequence`;
- a real **`.rbxmx`** clip, read back from the shipped KeyframeSequence;
- a folder of rendered frames, or a video, when there is no spec.

It measures. It does not taste. It can tell you the body froze for 12 frames; it
cannot tell you a kick should have been a punch.

## Ten-second start

```bash
py scripts/critic.py review clip.json --frames out/ --out review/
py scripts/fix.py clip.json --out clip.fixed.json
```

The review exits `0` only on `PASS`, so a build can gate on it. The fix prints
the before/after score and every joint it touched, and it keeps the original if
the pass makes the clip worse.

## The four things it looks for

| Category | Codes | The fault |
|---|---|---|
| **Stiff movement** | `STIFF_CORE`, `STIFF_FRAMES`, `STIFF_BODY`, `STIFF_SUPPORT` | the torso holds while a limb moves; the head axis never leaves one spot; the support leg is a straight pole |
| **Awkward pose** | `POSE_GUARD_DOWN`, `POSE_KNEE`, `POSE_FLOOR`, `POSE_SLIDE`, `POSE_BALANCE`, `POSE_OVEREXTEND` | both arms hang at the contact; the knee bends the wrong way; a foot is through the floor or slides; the mass is outside the feet; a joint is past 170° |
| **Bad timing** | `TIM_LINEAR`, `TIM_METRONOME`, `TIM_SNAP_BACK`, `TIM_NO_ANTICIPATION` | every segment is linear; the keys are evenly spaced; the clip returns to guard two frames after the contact; the anticipation is skipped |
| **Unnatural transitions** | `TRANS_POP`, `TRANS_LAST_KEY`, `TRANS_LOOP_SEAM`, `FRAME_POP` | a joint jumps 40°+ in one frame; the last key is a teleport; the loop seam snaps; the silhouette pops between two frames |

The exact thresholds are in `references/rubric.md`. Every number is a rule that
caught a real fault; do not tune one to turn a red line green.

A clip that cannot be read is not a pass: fewer than 2 keys, a strike with
fewer than 3 keys, a duration under 0.10 s, or a folder with fewer than 5 frames
is critical. A whole render that does not move is critical too. The two-key
strike, the one-frame render and the still sequence are the ways a bad clip
usually slips through.

## Read a finding like a shot note

```
CRITICAL STIFF_FRAMES    @0.43s f13  head 0.6 px, width 135 px
         the head axis moves 0.6 px across frames 13-22 while the silhouette
         changes 135 px; the body holds one block and only the limb moves

CRITICAL TIM_SNAP_BACK   @0.73s f22  2.0 frames
         the clip returns to its guard 67 ms after the contact at 0.73s
         (2.0 frames, 144 deg); the strike has no follow-through

WARNING  POSE_GUARD_DOWN @0.73s f22  upper -6/-6, lower -8/-8
         at the contact both arms hang near 0 deg; the guard is dropped

WARNING  FRAME_POP       @0.77s f23  17 px / IoU 0.54
         frame 23 jumps 8.2% of body height in one frame
```

The first number is the measurement. The second is the limit. The message names
the joint, the time and the frames. The fix line says what to change. None of it
says "this looks bad"; it says what moved, when, and by how much.

## The review step, in order

1. **Find the spec and the render.** The spec is the source of timing; the
   frames are the source of silhouette. If there is only one, say which check is
   missing. A spec-only pass has not seen the pose. A strike with fewer than 3
   keys or a folder with fewer than 5 frames is not a clip; the review says so.
2. **Run the review.**
   ```bash
   py scripts/critic.py review clip.json --frames out/ --out review/
   ```
   Use `--bg #727781` if the auto background mask includes a shadow or the
   floor. Use `--fps 30` for a folder or a video.
3. **Open `critic_sheet.png`.** Green box = silhouette. Yellow line = head
   axis. Red border = a flagged frame. If the sheet does not show the contact,
   the camera is on the wrong side; render the other angle.
4. **Read `report.md`.** The table is ordered critical first. The numbers block
   names the main joint and the fastest time.
5. **Fix the spec, not the threshold.**
   ```bash
   py scripts/fix.py clip.json --out clip.fixed.json
   ```
6. **Render the fixed spec.** Review the **new** frames. The old frames prove
   the old fault; they say nothing about the fix.
7. **Only then import to Studio.** A spec-level `PASS` is a pass of the data,
   not of the image.

## The fix pass: what it will and will not do

The fixer is conservative. It changes the spec only where the critic found a
measurable fault:

| Finding | The fix |
|---|---|
| `TIM_SNAP_BACK` / `TRANS_LAST_KEY` | add a recovery key at 55% toward the guard and move the guard 0.16–0.20 s later |
| `TIM_LINEAR` / `TIM_MOSTLY_LINEAR` | set the contact `out`, the segment before it `in`, the rest smooth |
| `TIM_METRONOME` | **not** auto-fixed; the keys are evenly spaced, so move them by hand |
| `STIFF_CORE` | add 8° of torso lean, 6° of counter-twist and a small head follow over the strike |
| `POSE_GUARD_DOWN` | copy the first key's guard arms into the contact |
| `STIFF_SUPPORT` | bend the support knee 6° and counter-rotate the ankle, `foot = -(upper + lower)` |
| `TRANS_LOOP_SEAM` | copy the first pose onto the last key at `t = duration` |

It never invents a new move, changes the clip's name, touches a passing clip,
or fixes a prop, a camera or a weapon grip. Those are authoring decisions; see
`references/fixes.md` for the manual version of each.

If the fixed spec scores lower, the pass is dropped and the original is kept. If
the fixed spec passes but the new render fails `STIFF_FRAMES`, the fix was in the
wrong place: change the pose, not the threshold.

## What good looks like

A strike that passes every rule has these beats — five for a punch, six for a
kick (the chamber is the kick's extra) — and the critic checks each one:

| Beat | At | What must be true |
|---|---|---|
| guard | 0% | feet planted, both fists up, torso bladed |
| anticipation | ~16% | the body coils **away** from the target; the support knee bends |
| chamber | ~40% | the striking limb is loaded; the torso is still moving |
| contact | ~56% | the limb is extended, the torso leans through, the head stays on target |
| follow-through | ~72% | the limb overshoots by 6–10°; the guard is still up |
| recovery | 100% | the pose returns to the guard over **0.12 s or more**, never two frames |

Punch ≈ 0.5 s, kick ≈ 0.8 s, 30 fps. The full angle tables are in
`references/poses.md` and in the animation skill's `pose-recipes.md`. Do not
re-derive them.

## Render frames the critic can use

With the animation skill:

```bash
blender --background <rig>.blend --enable-autoexec \
  --python scripts/anim_render.py -- spec.json out/
```

- **Plain grey** (`"plain": true`), one character, full body in frame. A busy
  avatar turns the mask into noise.
- **Two angles.** A right-leg kick is invisible from the left. Review `left/`
  and `front/` separately; the critic reads one folder at a time.
- **A fixed camera.** The frame checks compare the character's head axis to the
  frame; a camera move reads as body motion.
- **30 fps**, frames named `name_000.png`, `name_001.png`, … in order.
- No captions, no title cards, no letterbox in the review render.

## What it cannot see

The critic does not know the action was the right action; it does not judge
appeal, style, game feel, camera work, weapon grip or in-game blending. It
cannot see a foot planted on a slope, a hand that should be on a hilt, or a
transition into a walk. Those need the animation skill's own checks and your
eyes. A 100/100 clip can still be boring. The score is a floor, not a verdict.

## The rule this skill stands on

**Never lower a threshold to pass a clip.** Fix the keyframe. If the fix cannot
be made without changing the move, say so and change the move. The critic's job
is to keep you honest about the parts that can be counted.

## References

- `references/rubric.md` — every code, threshold, severity and score.
- `references/timing.md` — the five-pose skeleton, the contact window and easing.
- `references/poses.md` — guard, support, kick, torso and balance numbers.
- `references/frames.md` — how to render, mask, read the sheet and use video.
- `references/fixes.md` — the auto-fix and the manual fix for every code.
- `references/schemas.md` — the two specs, `.rbxmx`, frames, video and the bone map.

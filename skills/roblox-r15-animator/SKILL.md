---
name: roblox-r15-animator
description: Make Roblox R15 character animations with Blender, one move at a time. Asks the user to pick the move's variant and feel before animating, shows each result as a preview for approval, then writes Luau that builds a KeyframeSequence in Roblox Studio. Use whenever the user asks to create or change a Roblox R15 animation (punch, kick, slash, combo, dodge, skill, emote, idle, hit reaction, death). Works without a rig file or Blender add-on.
---

# Roblox R15 animator

Reply in the user's language.

## Rule 1: ask before animating, every time

Each time this skill is used, and again for every new move, ask with a choice box
(AskUserQuestion; a numbered list if there is no such tool). Do not open Blender or write a
spec until the user has answered. Ask even when the request looks clear.

Ask 2-4 questions, 2-4 options each, recommended option first. Fit them to the move:

| Move | Which one | Feel / extra |
|---|---|---|
| Punch | jab / cross / hook / uppercut | realistic / anime exaggerated; light and fast / heavy |
| Kick | front / roundhouse / side / sweep | same, plus jumping or grounded |
| Slash | diagonal down / horizontal / rising / overhead | one-handed / two-handed |
| Dodge | roll / sidestep / backflip / dash | distance, recovery speed |
| Skill | charge and release / rush / area slam / counter | number of hits |
| Emote, idle | name 3-4 concrete variants | calm / energetic, looping or not |

Also ask what it is for if unknown (combo step, skill, emote): that decides length and markers.

## Rule 2: one move, one preview, one approval

For a list of moves, never batch them. For each move: ask (rule 1), animate, audit, render,
show the preview beside the chat, ask "approve / change something", and only after approval
start the next move.

To show it: publish an artifact page containing the GIF if an artifact tool exists (keep it
private), or send the GIF file for side-panel display, or else give the file path.

## Motion requirements (apply to every move)

Create fluid, expressive, physically believable animation.

- Use full natural range of motion.
- Avoid stiff, robotic and restricted movements.
- Use full-body skeletal animation with IK/FK.
- Include shoulder and clavicle movement.
- Use anticipation, follow-through and overlapping action.
- Apply natural motion arcs and nonlinear easing.
- Include realistic weight shifting and body mechanics.
- Use expressive poses with clear silhouettes.
- Add secondary motion and subtle breathing.
- Ensure arms fully extend when required.
- Avoid moving individual limbs in isolation.
- Respect anatomical joint limits.
- Apply the 12 principles of animation where appropriate.

On blocky R15: there is no clavicle bone, so show shoulder movement with UpperTorso twist and
tilt plus the upper arm. Keep the feet apart and knees bent unless the user wants otherwise.
Start overlapping parts 2-4 frames apart (hips, then chest, then arm, then hand). All channels
share keys, so add an in-between key where hips and chest are mostly turned and the arm is only
part way (see `DRIVE` in the example). Do not use `in` easing over a short, large move: the last
frame snaps.

## Making a move

Requirements: Blender 4.x or newer, Python comes with it, ffmpeg for GIFs, Roblox Studio.

1. Copy `examples/punch_cross.py` to `<work folder>/<move>.py` and edit the poses.
2. Run (no window, does not touch any open Blender). If `blender` is not on PATH, use the full
   path, for example in PowerShell
   `& "C:\Program Files\Blender Foundation\Blender <version>\blender.exe" -b ...`
   `blender -b --factory-startup -P <skill>/scripts/r15anim.py -- <move>.py <outdir>`
3. Read the two `AUDIT` lines, then look at the frames yourself before showing the user:
   - `target miss` above 0.15 stud: a wrist or foot target is out of reach, move it closer.
   - `max_joint_step` above 45 degrees: look at the frames around it; it usually reads as a snap or a flip.
   - `foot_gap_min` below 1.1: legs may collide.
4. Show the GIF (rule 2). Change the spec and rerun until approved.
5. Put it in the game: run `<outdir>/<name>.lua` in Studio (command bar, or `execute_luau` in
   Edit). It builds `ReplicatedStorage.AnimSrc.<name>`, replacing one with the same name. For a
   long file pasted through a tool, tell the user if it is too large instead of trimming it.
6. Test in play mode with `KeyframeSequenceProvider:RegisterKeyframeSequence`. Uploading it as
   an animation asset publishes to the user's account: ask first.

## Pose spec

`CLIP = {"name", "end", "loop", "keys": [(frame, pose)], "markers": [(frame, name)]}`, 60 fps.
Every pose lists the same channels. `_ease` on a key shapes the segment ending there:
`smooth` (default), `in`, `out`, `linear`.

- Joints: `[rx, ry, rz]` degrees, as `CFrame.fromEulerAnglesYXZ`. `LowerTorso` may add `[px, py, pz]` studs.
- Torso: rx- leans forward, ry+ turns left, rz+ leans left, py- crouches.
- `RArm` / `LArm`: `[wrist target, elbow direction]`, relative to HumanoidRootPart (x right, y up, -z forward).
- `RFoot` / `LFoot`: `[x, forward, yaw (+ left), lift, toe pitch]`.
- Without an IK channel, set the arm or leg joints directly. `RightHand` / `LeftHand` are always direct.

## Mistakes to avoid

| Problem | Fix |
|---|---|
| Spin over 180 degrees goes the short way | add keys so no segment turns more than about 120 |
| Character snaps back at the end | do not move HumanoidRootPart; put turns in LowerTorso, move the character in code |
| Elbow or wrist flips | elbow direction should not be parallel to shoulder-to-wrist |
| Punch looks short | turn hips and chest into it and move the wrist target further forward |

## Limits

Blocky R15 proportions only. No weapon or tool joint: a welded weapon follows the hand, and the
preview does not show it. Preview uses blocks, not the user's avatar,
so always check the result in Studio.

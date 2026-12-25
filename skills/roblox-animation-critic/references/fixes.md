# Fixes — what to change, in what order

The fixer applies the conservative version of each fix below. This file is the
manual for the cases it leaves alone, and the explanation of what it did.

## The order

1. **Recovery** — a snap makes every other number meaningless; give the clip a
   landing first.
2. **Easing** — shape the contact and the windup after the timing is right.
3. **Body** — add the torso lean/twist and the head follow so the body reacts.
4. **Guard** — put the fists back at the contact.
5. **Support** — bend the support knee and counter-rotate the ankle.
6. **Loop seam** — copy the first pose to the last if the clip loops.

The fixer re-reviews after each pass and keeps the best; it never applies a pass
that lowers the score. It stops at `PASS` or after `--passes` (default 2).

## `TIM_SNAP_BACK` / `TRANS_LAST_KEY`

The fault: the contact is at 92% of the clip and the guard is two frames later.

**Auto:** extend the clip by 0.16–0.20 s, insert one key halfway between the
contact and the new guard, at 55% of the way back to the guard. Re-ease.

**Manual:** if the clip must stay 0.8 s, **remove** the old guard key and let
the contact be the last frame — but a strike that ends on the contact is not a
clip the player can return from. Better to make the clip 1.0 s and keep the
recovery. If the game needs 0.8 s, shorten the windup, not the landing.

Do not fix a snap by adding a hold at the guard; the pose still arrives too
fast. The time must come from somewhere.

## `TIM_NO_ANTICIPATION`

No auto-fix (the fixer does not invent a new beat). **Manual:** coil away from
the target for 3–5 frames (0.10–0.17 s) before the contact; move the first key
earlier or add one. Keep the guard readable at the start.

## `TIM_LINEAR` / `TIM_MOSTLY_LINEAR`

**Auto:** contact `out`, the segment before it `in`, the rest smooth.

**Manual:** if the clip is linear because the engine needs a constant speed,
say so and accept the warning. A stylised robotic or looping prop animation may
want linear keys; a strike does not.

## `TIM_METRONOME`

No auto-fix: the fixer re-eases, it does not retime keys, so the spacing does
not change. **Manual:** make the contact the shortest segment and give the
anticipation and recovery more time; the lengths are the fix.

## `TIM_TOO_FEW_KEYS` / `TIM_TOO_SHORT`

No auto-fix. A two-key strike is a cut, not a clip: add the guard, the contact
and the recovery. A clip under 0.10 s is a flash; give it at least 3 frames or
fold it into the attack that follows. This is a critical finding on purpose:
the alternative is shipping a still as an animation.

## `STIFF_CORE`

The fault: a limb travels 45°+ for 0.2 s while the torso and head hold.

**Auto:** add up to 8° of `UpTorso` lean, 6° of counter-twist, and a small head
follow at the chamber, contact and follow-through keys. It only adds when the
torso channel is already still (< 4° in the segment).

**Manual:** the lean should be **away** from the kick (a kick pushes the mass
back), the twist should open the striking hip, and the head should stay on the
target (counter 20–30%, not 100%). Do not add both a lean and a twist to a torso
that already moves; you will double the rotation.

## `STIFF_BODY`

No auto-fix (`STIFF_CORE` covers a segment; this is the whole clip). **Manual:**
move the upper torso and head at least 6° over the action. If the body must stay
still, the move is a limb flourish; change the move, not the check.

## `STIFF_SUPPORT`

**Auto:** bend the support knee 6° and set the ankle by
`foot = −(upper + lower)`, on both the Blender spec and the engine R15 spec.

**Manual:** the support leg should start with a small bend and straighten into
the contact; the ankle counter-rotation keeps the sole flat. If the support leg
is already moving 4°+ and the torso leans 5°+, the critic will not flag it; do
not add more.

## `POSE_GUARD_DOWN`

**Auto:** copy the first key's guard arms into the contact.

**Manual:** the guard at the contact is not the idle guard. The striking arm is
extended (or swung back for a kick); the off-hand stays at the chin. Use the
guard values from the first key for the off-hand and the strike-side arm's
counter-swing for the other.

## `POSE_OVEREXTEND`

No auto-fix. **Manual:** pull the joint back below 170°. If the action needs a
straight line, rotate the shoulder or torso instead of hyper-extending the
elbow, knee or spine. A joint at 180° will pinch on most Roblox rigs.

## `POSE_KNEE`

**Auto:** none (too easy to make worse).

**Manual:** a knee bends the shin **behind** the thigh. If the shin is in front,
flip the lower-leg sign, then set the foot so the sole is flat:
`foot ≈ −(upper + lower)` for the support leg; the kicking foot points.

## `POSE_FLOOR` / `POSE_FLOATING` / `POSE_SLIDE`

**Auto:** none.

**Manual:** raise or lower the root until the lowest sole is 0.00 at the contact
frame; counter-rotate the support ankle or reduce the hip twist to stop a slide.
A root that moves 1–2 studs is a lot; a 0.2-stud drop is a crouch.

## `POSE_BALANCE`

**Auto:** none.

**Manual:** widen the stance, shift the hips over the support, or lift the foot
sooner. A kick can leave the base briefly; a held pose cannot.

## `TRANS_POP`

**Auto:** the recovery fix handles the last-segment case. A fast contact is left
alone: a real punch elbows at ~2100 °/s.

**Manual:** if a mid-clip joint jumps 40°+ in one frame, add a breakdown key
halfway (the slerped pose) and give the segment one or two more frames. If the
jump is the contact, the speed may be intentional; check the sheet.

## `TRANS_FAST`

No auto-fix: 2400–3200 °/s is a warning band, not a proven pop. **Manual:** look
at the sheet and the clip; if the segment reads as a snap, add 1–2 frames or a
breakdown key. A real punch elbows at ~2100 °/s, so do not slow a clean contact
just to clear the warning.

## `TRANS_LOOP_SEAM`

**Auto:** copy the first pose onto the last key at `t = duration`.

**Manual:** a loop needs the last pose to equal the first, not just be close. If
the clip is not a loop, set `loop: false`; a one-shot that returns to guard and
is marked as a loop will snap every cycle.

## `TRANS_DUPLICATE`

No auto-fix (it is an info note). **Manual:** remove the key, or change its pose.
A key that adds nothing makes the timing numbers harder to read.

## `STILL_CLIP` / `FRAME_COUNT`

No auto-fix: these are render facts. **Manual:** check that the render sampled
the action, that the camera is on the character, and that the folder holds the
full clip (at least 5 frames). A still is not an animation; do not pass it.

## `FRAME_POP`

**Auto:** none. The spec fix above may solve it; if the frames still pop, the
spec has a key the frame review cannot see.

**Manual:** find the two frames, find the key on either side, and add a
breakdown. Do not lower `FRAME_POP_BODY`; a pop is a pop.

## `STIFF_FRAMES`

**Auto:** none directly. `STIFF_CORE`'s torso fix is the usual cure.

**Manual:** onion-skin the two frames, find the joint that did not move (torso,
head, support leg), and move it. If the joint data already moves but the frame
does not, the twist is around the camera axis; change the camera side or the
pose. A twist that only exists in the spec is not motion.

## What the fixer will not do

- invent a new move, a new pose or a new camera;
- change the clip's name or duration beyond the recovery;
- touch a passing clip;
- fix a prop, a grip, a weapon angle or a foot on a slope;
- hide a red gate by lowering a threshold;
- write a `.rbxmx` (it is read-only; the fixer exits 2 and asks for the source
  spec);
- touch a clip that already passes the spec checks.

If the fix cannot be made without changing the move, say so and change the
move. The critic's job is to keep you honest about the parts that can be
counted, not to author the animation.

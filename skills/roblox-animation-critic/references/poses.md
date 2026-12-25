# Poses — the numbers a critic can defend

These are the measured FK numbers from the animation skill's `pose-recipes.md`,
in the community R15 convention:

**Rest = the limb points straight down. X negative swings forward. Z positive
swings to the character's right. 1:1 degrees, both sides identical. Child
angles compound with the parent.**

Do not re-derive them. Use them to judge a pose and to write a fix.

## Arms

| Pose | Shoulder X | Shoulder Z | Elbow X | Reads as |
|---|---|---|---|---|
| guard, both | −34 … −45 | ±18 … 22 | −70 … −75 | fists at chin height |
| guard, tightened | −28 … −46 | ±24 … 30 | −80 … −86 | a coil |
| punch, extended | −92 | −6 | −6 | straight, just above horizontal |
| off-hand during a kick | −34 … −46 | +38 … 46 | −46 … −66 | flung wide, effort |
| strike-side arm at kick contact | +38 … +48 | −28 … −34 | −14 … −20 | swung down and back |

**Shoulder + elbow is the number that matters.** Over ~120° total and the
forearm points up over the shoulder. At the contact, both arms near 0° is a
dropped guard (`POSE_GUARD_DOWN`), not a relaxed pose.

## Kicking leg (right)

| Pose | UpperLeg X | LowerLeg X | Foot X | UpperLeg Z |
|---|---|---|---|---|
| stance, rear leg | +12 | −6 | −6 | +8 |
| anticipation, cocked | +34 | −28 | −6 | +14 |
| **chamber** | **−108** | **+110** | −34 | +14 … 30 |
| **contact** | **−132** | **+4** | −56 | +8 … 12 |
| follow-through | −116 | +18 | −44 | −12 … −14 |

A high kick needs the thigh past **−120**. Below −95 the leg sits at hip
height and merges with the torso silhouette; the viewer stops reading it as a
leg. That is a pose fault even when every joint is within range.

## Support leg

Nearly straight, with the ankle counter-rotated:

```
FK_Foot.X  ≈  −(FK_UpperLeg.X + FK_LowerLeg.X)
```

Typical support: UpperLeg X −4 … +6, LowerLeg X +6 … +16, Foot X by the
formula. A support leg that never bends while the other leg swings is
`STIFF_SUPPORT`: the whole body balances on a pole.

The fix bends the support knee 6° and sets the foot by the formula. It does not
straighten the kick.

## Torso and head

| Pose | TORSO Y (twist) | UpTorso Y (twist) | UpTorso X (lean) |
|---|---|---|---|
| guard | −12 | −14 | 0 |
| anticipation | −22 … −30 | −28 … −34 | −8 |
| contact | +20 … +26 | +30 … +44 | +28 … +30 |
| follow-through | +26 … +32 | +40 … +52 | +26 |

- Lean and most twist go on `UpTorso`. `TORSO` drives the legs too; leaning it
  tips the figure and slides the planted foot.
- The rig amplifies: `X = +15` on `UpTorso` swings the head 23°.
- Follow-through should overshoot the contact by 6–10° of twist. That overshoot
  is most of what makes the strike feel landed.
- The head stays on target: counter the torso twist by 20–30% on the head, not
  100%.

The draft's torso was `TORSO Y = 26` at the contact but `UpTorso Y = 0`, `Head
= 0`. The critic called that `STIFF_CORE`; the render showed a frozen body even
though one torso joint moved 20°. A joint-space twist that does not move the
silhouette is not body motion.

## Balance

- A kick's centre of mass goes outside the support foot; that is fine briefly.
  It is not fine while the pose **holds**.
- `POSE_BALANCE` fires when the mass is 0.45 studs outside the feet and the
  frame is slow (≤ 80 °/s).
- The fix is not "lean back more" by default: widen the stance, shift the hips
  over the support, or lift the foot sooner.

## Feet

- `POSE_FLOOR`: a sole below −0.06 studs. Raise the root or straighten the
  support leg.
- `POSE_SLIDE`: a planted foot travels > 0.25 studs in a non-locomotion clip.
  Counter-rotate the ankle or reduce the hip twist.
- `POSE_KNEE`: a knee bends behind the thigh, never in front of it. The check
  is skipped for locomotion and low lifts; a run's trailing shin is not an
  inverted knee.

## Props and weapons

The critic does not see a prop. It cannot tell whether a sword is upside down,
whether the grip is in the palm, or whether a spear passes through the arm.
Those are authoring facts; the animation skill's prop rules and your eyes own
them. Do not use a green score as proof that a weapon is held correctly.

## The silhouette test

At the contact, the pose should read as a shape in one colour:

- the striking limb is clear of the torso;
- the guard arm makes a second line;
- the head is above the shoulders, not merged into them;
- the support foot is under the mass;
- nothing is cropped by the frame.

If the silhouette needs a caption to explain it, the pose is not done.

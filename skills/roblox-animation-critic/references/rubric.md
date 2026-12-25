# The rubric — every code, number and verdict

The critic has one job: turn "it looks stiff" into a measurement with a time,
a joint and a limit. The thresholds below are the whole rule set. They live in
`scripts/criticlib.py`; this file explains them and why each one exists.

## What each input can prove

| Input | It proves | It cannot prove |
|---|---|---|
| pose spec | timing, joint travel, easing, loop seam, key spacing | what the silhouette looks like |
| frame folder / video | silhouette, head axis, one-frame pops, balance in the frame | why the leg moved; the spec may be fine and the render wrong |
| `.rbxmx` | the shipped KeyframeSequence, after export | the source authoring intent |
| frames + spec | both, and the two are checked against each other | whether the action was the right one |

A review with both is always stronger. The report says which checks were
skipped.

## The score and the verdict

Start at 100.

| Severity | Penalty | Meaning |
|---|---|---|
| `critical` | −22 | the clip is not shippable without a change |
| `warning` | −7 | a real fault; the clip can ship but it will read weak |
| `info` | −2 | a note, not a fault |

| Verdict | Rule | Exit |
|---|---|---|
| `PASS` | no critical and score ≥ 85 | 0 |
| `REVISE` | any critical, or score < 85 | 1 |
| `NOT READY` | 2+ criticals, or score < 60 | 1 |

The score is a rule count, not a taste score. A 100/100 clip can still be
boring or the wrong move. A 60/100 clip can be a deliberate style choice. The
verdict tells you whether the measurable floor is met; the sheet tells you
whether it is worth keeping.

## Strike detection

The strike-only checks (`POSE_GUARD_DOWN`, `TIM_SNAP_BACK`,
`TIM_NO_ANTICIPATION`, `STIFF_SUPPORT`) run only when the name, intent or key
notes contain one of:

`punch, kick, cross, jab, hook, roundhouse, uppercut, slash, swing, attack,
strike, hit, slam, cast, throw, melee, combat, shoot, shot, smash, swipe, lunge`

If the clip is a hit react or a death, those checks are skipped; the timing,
stiffness and transition checks still run.

## Spec checks

### Action peak

The critic ignores the last 15% of the clip when it looks for the action peak
(and at least the last 0.10 s). Without that window, a two-frame snap back to
guard always wins "fastest" and hides the contact the critic needs to judge.
The report prints both:

- **fastest** — the global maximum (this is where a snap shows up);
- **action peak** — the fastest frame before the last 15% (this is the contact).

### Stiffness

| Code | Severity | Trigger | Why |
|---|---|---|---|
| `STIFF_CORE` | critical if the segment is ≥ 0.20 s, else warning | a segment ≥ 0.10 s where a limb travels ≥ 45° and at least 60% of the core joints (LowerTorso, UpperTorso, Head) move < 3° | the body is one block while the limb acts. A punch or kick that leaves the torso still reads as a mannequin |
| `STIFF_BODY` | critical | the largest core-axis range over the whole clip is < 6° while a limb range is > 60° | the torso never reacts to its own action |
| `STIFF_FRAMES` | critical if the window is ≥ 8 frames, else warning | a run of ≥ 6 frames where the head axis moves ≤ 1.2% of frame width while the silhouette width changes ≥ 12% of frame width | the camera sees a frozen body. A joint-space twist that is invisible in this view does not count as motion |
| `STIFF_SUPPORT` | warning | a kick whose support leg moves < 4° and whose torso leans < 5° from the coil to the action peak | one straight leg holding all the weight reads as a pole |

The frame window is chosen by `length / (1 + head_px)`: long and still wins, but
a whole-clip window that includes the snap does not automatically beat the 15
frames where the body actually held.

### Pose

| Code | Severity | Trigger | Why |
|---|---|---|---|
| `POSE_GUARD_DOWN` | warning | at the contact key, both upper arms are within 18° of 0 and both lower arms within 25° of 0 | both arms hanging during a strike is a dropped guard; the silhouette loses its second line |
| `POSE_OVEREXTEND` | warning | any joint axis past ±170° | past the usable range; the rig will pinch or the pose will read broken |
| `POSE_FLOOR` | critical | a sole below −0.06 studs | the character is through the floor |
| `POSE_FLOATING` | warning | the lowest sole is above +0.10 studs for the whole clip and the clip is grounded | nothing touches the ground |
| `POSE_SLIDE` | warning | a planted foot travels > 0.25 studs in a non-locomotion clip | the character glides |
| `POSE_KNEE` | warning | a knee bends > 20° with the thigh lifted > 55° **and** the shin deviates forward past 0.25 | a knee bends behind the thigh, never in front of it |
| `POSE_BALANCE` | warning | the centre of mass is > 0.45 studs outside the support feet while the pose holds (speed ≤ 80 °/s) | the pose is falling, not striking |

The knee check runs only on the engine-native R15 spec, not on the Blender
schema (the two rigs have different bone axes). The floor, slide and balance
checks are R15 only.

### Timing

| Code | Severity | Trigger | Why |
|---|---|---|---|
| `TIM_TOO_FEW_KEYS` | critical | the clip has < 2 keys, or a strike has < 3 keys | a one-pose clip is a still; a two-pose strike is a cut, not a guard/contact/recovery |
| `TIM_TOO_SHORT` | critical | the whole clip is < 0.10 s | at 30 fps that is three frames; the audience reads it as a flash |
| `TIM_LINEAR` | warning | every segment is linear and there are ≥ 2 segments | every pose arrives at the same speed; the contact has no snap |
| `TIM_MOSTLY_LINEAR` | info | ≥ 60% of segments are linear (not all) | most of the clip is unshaped |
| `TIM_METRONOME` | warning | ≥ 4 segments, non-locomotion, the coefficient of variation of segment lengths < 0.10 | the clip has no fast or slow beat; a strike is not a metronome |
| `TIM_SNAP_BACK` | critical | a strike returns to its guard in < 0.12 s, moves > 30°, and the last pose is within 8° of the first | the strike has no follow-through or recovery; it snaps |
| `TRANS_LAST_KEY` | critical | the last segment is < 0.04 s and moves > 20° | the final pose is a one-frame teleport |
| `TIM_NO_ANTICIPATION` | warning | a strike's first segment is < 0.06 s and the clip is ≥ 0.30 s | the move starts at full speed; no coil |

### Transitions

| Code | Severity | Trigger | Why |
|---|---|---|---|
| `TRANS_FAST` | warning above 2400 °/s | a segment's peak joint speed | a real punch elbows at ~2100 °/s; 2400 is the scream line, not a normal strike. Check the sheet before changing it |
| `TRANS_POP` | critical above 3200 °/s | a segment's peak joint speed | 3200 °/s in one segment is a teleport, not a strike |
| `TRANS_DUPLICATE` | info | every joint moves < 1° across a key | the key adds no pose |
| `TRANS_LOOP_SEAM` | critical above 15°, warning above 8° | the first and last pose differ | a loop snaps on every wrap |
| `FRAME_POP` | critical if the step is ≥ 7% of body height or IoU < 0.40, else warning | a one-frame centroid step ≥ 5% of body height, > 3× the median step, with silhouette IoU < 0.72 | the silhouette teleports between two frames |

The 2400 °/s threshold exists because the `CrossPunch` example peaks at
2116 °/s at the elbow and is correct. The old 1700 line flagged every good
punch. A fast contact is not a pop; a two-frame return is. `TRANS_FAST` is the
warning band (2400–3200); `TRANS_POP` is the critical one (above 3200).

### Frame checks

The frame review downsamples each image to 320 px wide, finds the background
from the four corners (or `--bg #RRGGBB`, or alpha), and masks every pixel that
differs by more than 38 (sum of RGB). A folder with fewer than 5 frames is a
`FRAME_COUNT` critical; a folder or video longer than 120 frames is sampled,
and each finding keeps the **source** frame number and time (`index / fps`),
not the sample number. It measures:

- **bbox** — the character's box; the sheet draws it green.
- **head axis** — the centroid x of the top 22% of the bbox; the sheet draws it
  yellow. A head that does not move while the silhouette grows is a frozen
  body.
- **silhouette width** — the bbox width; the change over a window is the
  evidence that a limb is working.
- **centroid step** — the distance the mask centroid moves between frames, in
  pixels and as a share of body height. A pop is an outlier against the median,
  not just a big move.
- **IoU** — overlap with the previous mask; a real pop changes the outline, not
  just its position.

`STILL_CLIP` is critical when the whole sequence moves < 1% of frame height
and the width changes < 5%: the render is a still, not an animation.

### What the frame mask assumes

- One character, full body in frame.
- A near-plain background. A shadow, floor line, caption or second character is
  part of the mask and changes the centroid.
- A fixed camera. A camera move is body motion to this code.
- The head is the top of the silhouette. A weapon held above the head breaks
  the head axis; use the spec's joint checks and look at the sheet.

When the assumption is broken, the frame review is a hint, not a gate. Use
`--bg` to fix the background; use the spec-only review for timing.

## The fix's score rule

The fixer reviews the candidate after every pass. If the candidate's score is
not higher than the best so far, the pass is dropped and the best spec is kept.
It stops at `PASS` or after `--passes` (default 2). It never lowers a threshold.

## The one rule

**Never lower a threshold to turn a red line green.** Fix the keyframe. If the
fix cannot be made without changing the move, say so and change the move.

# Timing — the beat sheet the critic checks against

A Roblox combat animation is not real-life timing. It is 30 fps and it is read
on a phone. A real cross takes ~0.35 s to travel; Roblox needs the contact inside
0.15 s and the whole move inside 0.5 s. The critic measures the spec against
this skeleton.

## The beats

| Beat | When | Punch 0.5 s | Kick 0.8 s | Ease into this key |
|---|---|---|---|---|
| guard / idle | 0% | 0.00 s | 0.00 s | `out` (the first key has no incoming segment) |
| anticipation | ~16% | 0.08 s | 0.13 s | `in` (accelerate away from the guard) |
| chamber (kicks only) | ~40% | — | 0.32 s | `in` (accelerate into the load) |
| **contact** | ~56% | 0.14 s | 0.45 s | `out` (decelerate into the hit) |
| follow-through | ~72% | 0.22 s | 0.58 s | `smooth` |
| recovery | 100% | 0.50 s | 0.80 s | `smooth` |

The contact is the fastest **segment**, not the fastest single frame. If the
fastest segment is the return to guard, the clip has no contact; it has a snap.

The critic ignores the last 15% of the clip when it finds the action peak. That
is why a two-frame snap cannot hide the contact from the pose checks. The report
prints both peaks:

```
fastest:      RightUpperLeg at 0.77s, 2149 deg/s   <- the snap
action peak:  RightLowerLeg at 0.50s,  318 deg/s   <- the contact
```

## Contact window and recovery

- **Contact window**: 0.06–0.12 s at 30 fps (2–4 frames). Shorter is a
  teleport; longer is mush.
- **Recovery**: at least 0.12 s (4 frames) from the contact to the guard. A
  2-frame return is `TIM_SNAP_BACK`, critical.
- **Anticipation**: at least 0.06 s (2 frames). A clip that starts at full
  speed is `TIM_NO_ANTICIPATION`.
- **Follow-through**: the limb keeps moving after contact by 6–10°, then
  settles. A contact that stops dead reads as a collision, not a hit.
- **Minimum clip**: two keys for any clip, three for a strike (guard, contact,
  recovery), and 0.10 s total. Below that the critic reports
  `TIM_TOO_FEW_KEYS` or `TIM_TOO_SHORT` as critical. A two-pose cut is not an
  animation, however clean the two poses are.

The draft `roundhouse - pass 1` is the example: guard 0, chamber 0.40, contact
0.733, guard 0.80. The contact is at 92% of the clip, the last segment is two
frames and 144°, and all three segments are linear. The critic reports
`TIM_SNAP_BACK`, `TIM_LINEAR` and `STIFF_CORE`; the fix produces 1.00 s with a
recovery key at 0.87, contact 0.73, and smooth eases.

## Easing, and the engine's two traps

The spec's `ease` is an **intent**, on the key the segment arrives at:

| Spec | Meaning | Engine style | Engine direction |
|---|---|---|---|
| `in` | accelerate | `CubicV2` | `Out` |
| `out` | decelerate | `CubicV2` | `In` |
| `inout` / `smooth` | both ends | `CubicV2` | `InOut` |
| `linear` | constant speed | `Linear` | — |
| `constant` | step at the end | `Constant` | — |

- **`PoseEasingDirection.In` and `.Out` are backwards** for legacy reasons:
  engine `Out` accelerates, `In` decelerates. The animation skill's exporter
  maps the spec word; never hand-write the enum from the word.
- **`Cubic` is deprecated** with a direction bug. Use `CubicV2`.
- `smooth` is the Blender-era word for `inout`; the critic treats both as a
  smoothstep.

A clip with every segment `linear` is `TIM_LINEAR`: the strike arrives at the
same speed as the windup and the contact has no accent. The fix sets the
contact `out`, the segment before it `in`, and the rest smooth. It only does
this for `TIM_LINEAR` / `TIM_MOSTLY_LINEAR`; a clip with mixed eases is not
re-eased just because it has another finding.

## Spacing, not just duration

`TIM_METRONOME` checks the **lengths** of the segments, not the keys. If four
segments are all within 10% of the same length, the clip has no fast or slow
beat. A punch is allowed to be even? No: the contact should be the shortest
segment, the anticipation and recovery the longest. The check is skipped for
locomotion cycles, where even spacing is correct. The fixer does **not** retime
keys, so this warning stays open until you move them; re-easing alone will not
clear it.

## 30 fps

The engine samples at 30. Extra keys at 60 do not make it smoother; they make
the curves noisier. A 2-frame move at 30 fps is 0.067 s — that is the smallest
beat the audience can read as a hit. Do not use it for a recovery.

## What the critic does not time

- The **camera**: a shot list has its own pacing rules (`references/cutscenes.md`
  in the animation skill).
- **Game feel**: input cancel windows, hitstop, hitboxes and blend times live in
  the game, not the clip.
- **Blend transitions**: a 0.1 s fade from idle to attack can hide a hard first
  frame; the critic reviews the clip, not the Animator graph.

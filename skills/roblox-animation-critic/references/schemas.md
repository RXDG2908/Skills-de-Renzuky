# Schemas — the three ways in

The critic reads the two pose-spec dialects, the shipped `.rbxmx`, and plain
frames. It normalises all of them to one internal clip.

## 1. Blender pose spec (`roblox-animation`)

```json
{
  "name": "roundhouse",
  "fps": 30,
  "duration": 0.8,
  "w": 900,
  "h": 760,
  "plain": true,
  "views": {"left": [-1.0, 0.0, 0.08]},
  "properties": {"ARM_IK_FK.L": 0.0, "LEG_IK_FK.R": 0.0},
  "keyframes": [
    {
      "t": 0.0,
      "ease": "out",
      "_note": "guard",
      "bones": {
        "TORSO":    {"rot": [0, -12, 0]},
        "UpTorso":  {"rot": [0, -14, 0]},
        "HEAD":     {"rot": [0, 16, 0]},
        "ROOT":     {"loc": [0, 0, 0]},
        "FK_UpperLeg.R": {"rot": [12, 0, 8]},
        "FK_LowerLeg.R": {"rot": [-6, 0, 0]},
        "FK_Foot.R":     {"rot": [-6, 0, 0]},
        "FK_UpperArm.R": {"rot": [-40, 0, -20]},
        "FK_LowerArm.R": {"rot": [-70, 0, 0]}
      }
    }
  ]
}
```

- `ease` is on the key the segment **arrives at**.
- `rot` is degrees, `loc` is studs. `ROOT` is the only bone that uses `loc`.
- The first beat must contain every bone that is keyed later (the renderer's
  constant-extrapolation trap). The critic reports `STIFF_*` if a bone is
  frozen, not an import error; the animation skill's renderer will hard-fail on
  the missing first beat.
- `"smooth"` is the Blender word for a smoothstep; the critic treats it as
  `inout`.

## 2. Engine-native spec (`rxz Animation + Cutscenes`)

```json
{
  "name": "CrossPunch",
  "rig": "R15",
  "fps": 30,
  "duration": 0.5,
  "loop": false,
  "priority": "Action",
  "grounded": true,
  "locomotion": false,
  "markers": [{"name": "Contact", "t": 0.14}],
  "keys": [
    {
      "t": 0.0,
      "ease": "linear",
      "pose": {
        "LowerTorso": [0, 6, 0],
        "UpperTorso": [-5, 10, 0],
        "Head": [3, -14, 0],
        "LeftUpperArm": [20, 0, 16],
        "LeftLowerArm": [98, 0, 0],
        "RightUpperArm": [24, 0, -14],
        "RightLowerArm": [102, 0, 0],
        "LeftUpperLeg": [14, 0, 0],
        "LeftLowerLeg": [-12, 0, 0],
        "LeftFoot": [-2, 0, 0],
        "RightUpperLeg": [-8, 0, 0],
        "RightLowerLeg": [6, 0, 0],
        "RightFoot": [2, 0, 0]
      }
    }
  ]
}
```

- 16 R15 joints, one pose each, every key. The critic tolerates missing joints as
  identity, but the engine build wants the full tree.
- `root` on a key is the whole-character translation.
- `markers` are for the author; the critic infers the action peak from the
  fastest frame before the last 15%. A `Contact` marker is still useful to a
  human reading the report.
- `locomotion: true` turns foot travel into stride (not slip) and skips the
  metronome/knee checks.

## 3. `.rbxmx`

The critic reads the real `KeyframeSequence`:

```
KeyframeSequence
  Keyframe (Time)
    Pose (Name, CFrame [R00..R22, X..Z], EasingStyle, EasingDirection)
```

- CFrame matrices are converted back to Euler XYZ degrees with the same
  `R = Rz * Ry * Rx` convention as `CFrame.Angles`.
- The engine easing enums are mapped back to the spec intent: engine `Out` =
  `in`, engine `In` = `out`, `InOut` = `inout`. `Linear` = `linear`.
- The `.rbxmx` is **read-only**: the fixer refuses to write one. Fix the source
  spec and rebuild; the baked file is an export, not a source.

## 4. Frames and video

- Frames: a folder of `.png`, `.jpg`, `.jpeg` or `.webp`, named in numeric order
  (`left_000.png`, `left_001.png`, …). The critic natural-sorts the names.
- Video: `.mp4`, `.mov`, `.webm`, `.mkv`, `.avi`, `.m4v`. The critic runs
  `ffmpeg -vf fps=<fps>` into a temp folder, reviews at most 120 frames, writes
  the sheet, and deletes the temp folder.
- `--fps` sets the time base for a folder or video. It defaults to the spec's
  fps when a spec is passed, otherwise 30.

## The bone map

The Blender spec uses control names; the critic normalises them to R15 joints:

| Blender | R15 |
|---|---|
| `TORSO` | `LowerTorso` |
| `UpTorso` | `UpperTorso` |
| `HEAD` | `Head` |
| `ROOT` | `HumanoidRootPart` |
| `FK_UpperArm.L/R` | `LeftUpperArm` / `RightUpperArm` |
| `FK_LowerArm.L/R` | `LeftLowerArm` / `RightLowerArm` |
| `FK_Hand.L/R` | `LeftHand` / `RightHand` |
| `FK_UpperLeg.L/R` | `LeftUpperLeg` / `RightUpperLeg` |
| `FK_LowerLeg.L/R` | `LeftLowerLeg` / `RightLowerLeg` |
| `FK_Foot.L/R` | `LeftFoot` / `RightFoot` |

The engine spec already uses the R15 names; the map is an identity for them.

## Easing words

| Spec word | Internal | Engine |
|---|---|---|
| `linear` | linear | `Linear` |
| `constant` | constant | `Constant` |
| `in` | accelerate | `CubicV2` + `Out` |
| `out` | decelerate | `CubicV2` + `In` |
| `inout` | both | `CubicV2` + `InOut` |
| `smooth` | smoothstep | `CubicV2` + `InOut` |
| `elastic` | overshoot | `Elastic` + `Out` |
| `bounce` | bounce | `Bounce` + `Out` |

The engine's `In`/`Out` direction names are backwards; the exporter maps them.
Never hand-write a direction from the spec word.

## Where the files go

```
skills/roblox-animation-critic/
  SKILL.md
  scripts/critic.py       review a spec, frames or video
  scripts/fix.py          fix the spec, re-review, keep the best
  scripts/criticlib.py    the core (matrix, mask, FK, rules)
  scripts/selftest.py     the shipped examples, asserted
  examples/               draft, fixed and engine punch specs
  references/             this file and the five rules files
```

A render folder sits next to the spec (`out/left_000.png`); a review folder sits
next to the render (`review/report.md`, `review/critic_sheet.png`,
`review/review.json`). None of these are part of the skill download.

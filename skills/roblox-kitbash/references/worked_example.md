# Worked example: a small crate turret

This is a small, made-up walk-through of the method. The numbers are illustrative, written to show the format; they are not output from a real run and there is no screenshot attached. Everything is generic. The step numbers below follow `SKILL.md` (Step 0 to Step 7) in order; the blockout check and the check after detail both use the Step 5 scoring and are shown where they happen. Round 0 is the first comparison and score (free). Fix rounds, each a fix plus a re-score, are counted in total for the whole model (blockout and detail fix rounds together, maximum 3). The kit table in Step 2 matches `parts_kit_example.json` part for part, and the part counts in Steps 0, 4 and 6 add up to the same total.

**Request:** "Build ONE small crate turret in Roblox Studio from this concept sketch. Use the kitbash skill." Scale: 1 unit = 1 stud, a character is about 5 studs tall, so this turret is a bit shorter than the player. Nothing existing is edited (this is a new Model), so no backup is needed; had it been an existing model, the first action would be duplicating it into ServerStorage as `Backup_CrateTurret_<date>`.

## Step 0: Intake and budget

- Reference: one sketch, front three-quarter view, large enough to read (well over 300 px).
- Tool: Roblox Studio, Parts only.
- Size class: small prop (estimated longest side about 7 studs, under 8). Class range: 5 to 20 parts. **Planned for this model: 12 parts.** Class maximum: 20 parts.

## Step 1: Concept notes

Silhouette features (what stays recognisable if filled in black):
1. Wide, low crate-like base.
2. Small swivel ring between base and head.
3. Compact box-shaped head, narrower than the base.
4. One long, thin barrel sticking out of the front of the head.

Key ratios:
- Barrel length is about 1.6 times the base width.
- Base is about half of the total height; the head is about 40 percent of it.

Moving parts and pivots: the head (with the barrel) rotates around Y, pivot on the swivel ring axis. The barrel does not move.

Materials: wood-look SmoothPlastic for the crate, dark Metal for ring, head, barrel and small parts, one orange Neon accent (a small light on the head). That is 2 main materials plus 1 accent.

Unknowns: the back of the head is not visible in the sketch. Assumption: flat, with a small vent. Asked the user to confirm.

## Step 2: The kit (12 kit parts, shown as 2 contact sheets)

The kit has 3 different base shapes (box, upright cylinder, block with a sloped front), 3 different business-end parts (thin barrel, twin barrel, flared nozzle) and 4 small parts. This model uses one base and one business end; the others stay in the kit so the next turrets do not all look alike.

Contact sheet 1 (5 parts):

| Part | Role | Size (X, Y, Z studs) | Origin | Sockets | Parts per copy | Material |
|---|---|---|---|---|---|---|
| `base_crate` | base, box | 3.0 x 2.0 x 3.0 | bottom center | `top_mount` (0, 2.0, 0) | 1 | crate wood |
| `base_drum` | base, upright cylinder | 2.8 x 2.2 x 2.8 | bottom center | `top_mount` (0, 2.2, 0) | 1 | dark metal |
| `base_wedge` | base, sloped front | 3.4 x 1.4 x 3.4 | bottom center | `top_mount` (0, 1.4, 0) | 2 | dark metal |
| `swivel_ring` | joint | 1.6 x 0.3 x 1.6 | bottom center, on the Y axis | `bottom` (0, 0, 0), `top_mount` (0, 0.3, 0) | 1 | dark metal |
| `head_box` | head | 1.8 x 1.6 x 2.4 | bottom center, on the Y axis | `bottom`, `barrel_mount` (0, 0.8, -1.2), `light_mount` (0, 1.6, 0.4), `vent_mount` (0, 0.8, 1.2) | 1 | dark metal |

Contact sheet 2 (7 parts):

| Part | Role | Size (X, Y, Z studs) | Origin | Sockets | Parts per copy | Material |
|---|---|---|---|---|---|---|
| `barrel_thin` | business end | 0.4 x 0.4 x 4.8 | rear end center | `rear`, `collar_1` (0, 0, -1.2), `collar_2` (0, 0, -3.6), `muzzle` (0, 0, -4.8) | 1 | dark metal |
| `barrel_twin` | business end | 1.4 x 0.4 x 4.2 | rear end center | `rear`, `muzzle` | 3 | dark metal |
| `nozzle_flare` | business end | 1.0 x 1.0 x 2.0 | rear end center | `rear` | 2 | dark metal |
| `strap_band` | small detail | 0.15 x 1.9 x 0.4 | bottom center | none | 1 | dark metal |
| `barrel_collar` | small detail | 0.6 x 0.6 x 0.3 | center | none | 1 | dark metal |
| `vent_panel` | small detail | 0.9 x 0.6 x 0.1 | center | none | 1 | dark metal |
| `accent_light` | small detail | 0.35 x 0.35 x 0.35 | bottom center | none | 1 | accent |

Needing a new part later (for example a muzzle cap) would mean: propose it, show it, continue only after the user says OK (approval mode `ask`). In `no_questions` mode it would be added, shown, and listed as new in the report.

## Step 3: Proportion blockout

Coordinates: origin at the bottom center of the base, Y up, the barrel points toward -Z. A 0.1 stud overlap is used at every socket. Blockout uses 4 parts. The table shows the blockout as it stood after the fix round described in the blockout check below.

| Part | Size | Center position (X, Y, Z) |
|---|---|---|
| `base_crate` | 3.0 x 2.0 x 3.0 | (0, 1.00, 0) |
| `swivel_ring` | 1.6 x 0.3 x 1.6 | (0, 2.05, 0) |
| `head_box` | 1.8 x 1.6 x 2.4 | (0, 2.90, 0) |
| `barrel_thin` | 0.4 x 0.4 x 4.8 | (0, 2.90, -3.50) |

Result: total height 3.7 studs, total length 7.1 studs (head back at z = +1.2, barrel tip at z = -5.9).
Ratio check: barrel 4.8 / base width 3.0 = 1.6 (target 1.6); head height 1.6 / 3.7 = 43 percent (target about 40 percent, 7.5 percent off).

### Step 3 check: the 3-angle comparison of the blockout (Step 5 scoring, before any detail)

Round 0 (first comparison, free). The head was built 2.2 studs high by mistake, so the head ratio was 2.2 / 4.3 = 51 percent (28 percent off the 40 percent target):

| Item | Front | Side | Three-quarter | Lowest | Action |
|---|---|---|---|---|---|
| Silhouette | 4 | 4 | 4 | 4 | none |
| Proportions | 2 | 2 | 3 | 2 | head too tall, resize to 1.6 |
| Key shapes | 5 | 5 | 5 | 5 | none |
| Detail density | not checked | not checked | not checked | n/a | blockout only |
| Materials and colours | not checked | not checked | not checked | n/a | blockout only |

Fix round 1, after the fix (head 1.6 high, the numbers in Step 3): silhouette 4, proportions 4 (43 percent against 40), key shapes 5. The blockout passes (silhouette and proportions are 4 or higher), so detail may start. Fix rounds used so far: 1 of 3 (round 0 does not count; the 3 are counted together for blockout and detail).

## Step 4: Detail from the kit

Detail is added only after the blockout passed, spent mostly on the head and barrel. All details use kit parts, so no new parts were needed.

| Kit part | Copies | Placement (center, X, Y, Z) | Parts |
|---|---|---|---|
| `strap_band` | 4 | (+1.5, 1.0, +1.5), (-1.5, 1.0, +1.5), (+1.5, 1.0, -1.5), (-1.5, 1.0, -1.5), one per crate corner | 4 |
| `barrel_collar` | 2 | (0, 2.9, -2.3) and (0, 2.9, -4.7), at the barrel sockets `collar_1` and `collar_2` | 2 |
| `vent_panel` | 1 | (0, 2.9, 1.2), on the back of the head | 1 |
| `accent_light` | 1 | (0, 3.825, 0.4), bottom 0.05 studs inside the head top | 1 |

The light adds 0.3 studs above the head, so the overall height becomes 4.0 studs.

Part tally (matches `example_model` in `parts_kit_example.json`):

| Kit part | Copies | Parts each | Parts |
|---|---|---|---|
| `base_crate` | 1 | 1 | 1 |
| `swivel_ring` | 1 | 1 | 1 |
| `head_box` | 1 | 1 | 1 |
| `barrel_thin` | 1 | 1 | 1 |
| `strap_band` | 4 | 1 | 4 |
| `barrel_collar` | 2 | 1 | 2 |
| `vent_panel` | 1 | 1 | 1 |
| `accent_light` | 1 | 1 | 1 |
| **Total** | | | **12** |

## Step 5: Side-by-side check after detail

Ratios now: head 1.6 / 4.0 = 40 percent, barrel 4.8 / 3.0 = 1.6.

| Item | Front | Side | Three-quarter | Lowest | Note |
|---|---|---|---|---|---|
| Silhouette | 5 | 5 | 4 | 4 | back corner of the head slightly rounder in the sketch |
| Proportions | 5 | 5 | 4 | 4 | the three-quarter view makes the barrel look about 8 percent shorter than the sketch |
| Key shapes | 5 | 5 | 5 | 5 | all four present |
| Detail density | 4 | 4 | 4 | 4 | richest on head and barrel; the crate top is still a large flat face |
| Materials and colours | 5 | 5 | 4 | 4 | accent light a bit larger than in the sketch |

All lowest scores are 4 or higher, so the check passes. No further fix round was needed after detail, so the total stays at 1 fix round (3 allowed, blockout and detail counted together).

## Step 6: Technical checks

- Connectivity: every part overlaps its neighbour by 0.05 to 0.1 studs at a socket; 0 floating parts. The straps are 1.9 studs high so their faces are not coplanar with the crate.
- Studio: model anchored, PrimaryPart = the `base_crate` copy, grouped as `CrateTurret`, CanCollide, CanQuery and CanTouch off for straps, collars, vent and light.
- Budget: **12 parts used, 12 planned, 20 maximum for a small prop. Not over budget** (the kit parts the model did not use cost nothing).
- Names: `CrateTurret_Base`, `CrateTurret_Ring`, `CrateTurret_Head`, `CrateTurret_Barrel`, `CrateTurret_Strap1` to `Strap4`, `CrateTurret_Collar1` and `Collar2`, `CrateTurret_Vent`, `CrateTurret_Light`.

## Step 7: Report

- Built: CrateTurret in Roblox Studio, 12 parts (12 planned, class maximum 20, not over budget). Budget applied: the small prop row of the size-class table (the user gave no budget of their own).
- Comparison and scores: the tables above; 1 fix round used of 3 (round 0 was free; blockout and detail fix rounds counted together).
- New kit parts: none (the kit itself, 12 parts, was created at the start).
- Still not matching: head back corner slightly less rounded than the sketch; accent light a bit large; crate top is a large flat face.
- Checks not done: none ("not checked" only for detail and materials during the blockout round).
- Ready for the next model when you are.
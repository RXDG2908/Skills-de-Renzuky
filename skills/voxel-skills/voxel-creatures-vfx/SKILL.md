---
name: voxel-creatures-vfx
description: Build voxel creatures, weapons and objects for Roblox with the stud texture AND visual effects in the style the user picks - soft (glows, mist, spinning energy blades, own particle textures), studded cubes, or a mix - with elemental aura, orbit, breath attack with charge-up, ground rupture and shockwave, roar, slam, powered-up aura and death burst, in fire, ice, void, lightning, poison, holy, water, nature or blood. Use when the user wants a voxel creature, boss, pet, weapon or object with VFX, particles, aura, powers or a breath attack, says "criatura voxel con efectos", "con vfx", or runs /voxel-creatures-vfx. Without effects use voxel-creatures.
---

# Voxel Creatures VFX

The same models as `voxel-creatures` plus effects. Reply in the user's language.

1. **Read `../voxel-creatures/SKILL.md` and follow it**, starting with its questions: what, quality, VFX style and
   animations, as options to pick, skipping whatever the request already says. Get the model right WITHOUT effects first.
2. **Style.** Never choose it silently. Ask "¿cubos con stud o lisos?" if the request does not say:

   | style | looks like |
   |---|---|
   | `soft` (lisos) | no cubes: glows, mist, shards or flames, light trails, energy blades spinning around the body |
   | `cubes` (cubos con stud) | every particle is a little Roblox block: cube aura, orbiting cubes, blocks bursting out of the floor |
   | `mix` (mezcla) | both at once. The Glaciar dragon |

   All three have the mouth charge, shock rings, glowing ground cracks, light and camera shake.
3. **Element.** Take it from the request (a lava golem is fire). If it could be several, ask with options:
   `fire ice void lightning poison holy water nature blood`, Spanish names work too.
4. The design needs `effect_point('Core', ...)` inside the body and, if it breathes, `effect_point('Mouth', pos, direction,
   'Head')`. Without a Mouth there is no breath. The palette's glow should match the element.
5. **Build:**

       blender -b --factory-startup -P <this skill>/scripts/build_vfx.py -- <name>.py --quality <q> --element <e> --style <s> --anims <list> --export

6. **Look at `<Name>_vfx_sheet.png`.** The creature must still read: effects frame it, they do not cover the face. The
   element is recognisable without being told. To tune one model put `VFX = {...}` in its design file with any value from
   `scripts/presets.py` (`rate`, `shards`, `shake`, `motif`...); do not edit the presets for one model.
7. **Roblox:** `../voxel-creatures/references/roblox.md`. The setup script installs `VoxelVFX` and `VoxelAnim`. They share
   the attributes and the timing (strike at 0.95 s, slam at 0.8 s):

   | attribute on the model | effect |
   |---|---|
   | `Breath` = true / false | energy gathers in the mouth, strike with ground rupture, then the breath; it breaks the floor where it lands |
   | `Roar`, `Slam` = `workspace:GetServerTimeNow()` | shock rings from the mouth / rupture under the feet |
   | `Power` = true / false | full aura: rage, boss phase, rare weapon |
   | `Open` = true / false | an open chest shows the full aura too |
   | `Dissolve` = true | bursts and vanishes (death) |
   | `VFX` = false | turns everything off |

   Effects are visual only. Damage, cooldowns and hits belong in a server script.

8. **Sound:** step 5 of `../voxel-creatures/SKILL.md`. Included if they asked for it, offered once at the end if not. It
   follows the same attributes, so it stays in time with the effects.

The render is one frozen moment drawn from the same numbers, not a recording of Roblox. Say so, and check the real thing
in Studio when it is connected (how: end of `../voxel-creatures/references/animation.md`). Effects stop at 12 times
the height of the model (350 studs at most) and lower themselves on a slow computer ("Keep it light" in `voxel-creatures`).
For crowds use `cubes`, lower `rate` and `shards`.

## Our own particles

`textures/` holds our drawings: blade, shard, wisp, ring, flame, bolt, drop, leaf (2x2 flipbooks, white with alpha, see
`sheet.png`). `textures/ids.json` holds the ids of those already uploaded to the user's account; the export uses them by
itself. With an empty id a stock Roblox picture stands in and the report says which. To upload one: tell the user which
files, get their yes (uploads are permanent and moderated), upload it as an image, write the id in `ids.json` and export
again. Those ids belong to one account: in somebody else's game, upload them again there.
A new shape: add a function to `scripts/make_particles.py`, run it, look at `sheet.png`, upload it.

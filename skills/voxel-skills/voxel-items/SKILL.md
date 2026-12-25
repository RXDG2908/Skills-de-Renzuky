---
name: voxel-items
description: Build voxel items for Roblox out of small stud-textured cubes - swords, axes, staffs, bows, guns, shields, tools, potions, keys, gems, food, coins - as something the player holds in the hand (Tool with grip and swing), a pickup that floats and turns, or a display piece, with optional VFX and SFX. Use when the user asks for a voxel weapon, item, tool or pickup for Roblox, says "hazme una espada", "un arma", "un item", or runs /voxel-items. For chests, doors, furniture and vehicles use voxel-objects; for living things use voxel-creatures.
---

# Voxel Items

Things a player picks up or holds. Same engine as `voxel-creatures`: **read `../voxel-creatures/SKILL.md` for the rules of
design, building and checking, and use its scripts.** Only what is different is here. Reply in the user's language.

## Ask first (`AskUserQuestion`, one call, skip what the request answers, recommendation first)

| header | question | options |
|---|---|---|
| Qué | which one? Four concrete ideas for what they said ("una espada" → four different swords) | 3 or 4, one line on the look of each |
| Calidad | how many cubes? | Bajo · Normal · Alto · Ultra; say that Medio exists and can be typed |
| Efectos | what should the effects look like? | Cubos con stud (every particle is a little Roblox block) · Lisos (smooth glow, mist, trails, no cubes) · Mezcla · Sin efectos |
| Uso | how is it used? | En la mano · En la mano, en primera persona (se desenvaina con animación) · Flota y gira para recoger · De exhibición, quieta |

With effects and no element in the request, ask it in a second call together with the palette.
Suggest normal or medium for what many players will carry, high or ultra for one legendary piece.

## Design

- Start from `../voxel-creatures/examples/espada.py`; curved blade with a sheath: `katana.py` and `saya.py` (built separately, they
  fit because they share the same height frame). Standing up, **handle at the bottom**, flat side facing -Y, one bone.
- Read it by its outline: one exaggerated feature (guard, head, crystal), 2 materials plus one glow.
- The grip is at least 1.2 studs long and no thicker than 0.6, or the hand disappears in it.
- Held: 5 to 7 studs a greatsword, 3 to 4 a one-handed weapon, 1 to 2 a potion or key.
- Add `effect_point('Core', ...)` where the power is (blade, gem), even without VFX.

## Build and install

| use | `--anims` | then |
|---|---|---|
| hand | `none` (floating would pull it out of the hand) | `../voxel-creatures/scripts/make_tool.luau`: set `NAME`, `GRIP`, `LENGTH`, `TURN`; run it in Edit after the setup script. Leaves a Tool in StarterPack that plays Roblox's slash on click |
| hand, first person | `none` | see below |
| pickup | `float` | nothing |
| display | `none` | nothing |

With VFX build with `voxel-creatures-vfx`. `Power` = true is the charged, rare look.
The Tool only plays the swing and sets `Attack` on the model. Damage is not included: offer it, always on the server.

## First person, with a sheath

`scripts/first_person_setup.luau` is the fire katana, complete and tested. With `Katana` and `Saya` (both already set up)
in the Workspace run it in Edit: it makes the Tool of slot 1 (key 1), `ReplicatedStorage.KatanaFire` and locks the camera
in first person. For another weapon copy it and change:

- `SCALE`, `GRIP`, `GUARD`, `TIP`: size in the hand, where it is held, where the blade starts and ends on the model.
- `DRAW`, `SHEATHED`, `SWINGS`: poses in view space (hand, direction of the blade, direction of its back) with a second each.
  `still` rests on the pose, `in` is a straight pull, the rest are flown through. Keep the last one equal to `rest`.
- `CLICK`, `PULL`, `OUT`, `REST`: the moments. The sound bank has the same seconds: change both.
- `GAZE`: how much the eyes follow the blade. The player always walks and looks around freely: the turn is added after the
  camera moves and removed before it moves again. Never set the camera to Scriptable for this.
- `OWN`, `HOT`, `LAVA`, `EMBER`: particles (ids of `voxel-creatures-vfx/textures/ids.json`) and colours.

Learned: make the models once when the player spawns, or they are still loading on the first draw. `LightEmission` above
0.3 turns fire white against a sky. Flames stay in the air only during a cut; walking, they would hit the eyes.

Sound: `voxel-creatures-sfx/banks/katana_fire.json`, installed with `--model KatanaFire --height 6.7 --store`.

## Sound

Asked for → follow `voxel-creatures-sfx`. Not mentioned → when it is finished ask once: "¿Le agrego SFX a la espada?".
Moments: equip (event `draw`), swing (event `attack`), hum of a rare one, pick up.

## Tested and not

Tested in Studio: `make_tool.luau` (grip, tilt, slash) on an R15 avatar with a stand-in; the fire katana in first person
(draw while walking, two cuts, put away, draw again, dying with it in the hand) with its sound.
Not tested: two real players at once (what the others see was only looked at on one screen), R6 avatars, phones and
controllers, `VoxelVFX` on something held.

---
name: voxel-creatures
description: Build original voxel creatures for Roblox out of small cubes, every cube showing one Roblox stud - dragons, bosses, pets, monsters, animals, characters - at a quality the user picks (low, normal, medium, high, ultra = more and smaller cubes), with optional animations (idle/AFK, walk, run, fly, breath, roar, slam, bite). Rigged, checked with renders, exported as FBX with a Studio setup script. Use when the user asks for a voxel or cube-built creature, boss, pet, monster or character for Roblox, says "criatura voxel", "hazme un dragon de cubos", wants to animate one of these models, or runs /voxel-creatures. Weapons and held items: voxel-items. Chests, props and vehicles: voxel-objects. With particles, aura or powers: voxel-creatures-vfx. For chunky creatures made of long rotated blocks use stud-creatures.
---

# Voxel Creatures

One design, described with solid shapes in studs, gets filled with cubes. The quality only changes how many cubes.
**The stud texture (`textures/studs.png`) is on every cube, always**, glowing ones included. Never offer to remove it.

This file is also the shared base of `voxel-items` (held things) and `voxel-objects` (props, vehicles): if the request is one of
those, open that skill first, it has its own questions. `voxel` is the menu.

Reply in the user's language. Code and file names stay in English.

## 1. Ask first, with options to pick

Never build from a vague request ("hazme un zorro de 3 colas"). Ask with the selectable question tool (`AskUserQuestion`), in
the user's language, the recommendation first. At most four questions of four options per call ("Other" is added by the tool).
**Skip every question the request already answers**; if it answers all of them, build.

**First call: what it is**

| header | question | options |
|---|---|---|
| Qué | Which one? Four concrete ideas for what they said, never categories | each with one line on its look, pose and mood |
| Calidad | How many cubes? Say here that Medio exists and can be typed | Alto (defined, good in a fight) · Normal (pets, many at once) · Ultra (a showpiece, one at a time: the heaviest) · Bajo (crowds, phones) |
| Efectos | What should the effects look like? | Cubos con stud (every particle is a little Roblox block) · Lisos (smooth: glow, mist, trails, energy blades, no cubes) · Mezcla (both, like the Glaciar) · Sin efectos |
| Animaciones | Which ones? (several can be chosen) | AFK (breathes, looks around, tails and wings move) · Caminar y correr · Ataques (breath, roar, slam, bite) · Volar (only if it could) |

**Second call: how it is.** Only what is still open, and only if it changes the result:

| header | question | options |
|---|---|---|
| Elemento | only with effects | the four that suit the idea (fire, ice, void, lightning, poison, holy, water, nature, blood) |
| Colores | which palette? | three or four palettes named by their colours, matching the element |
| Uso | what is it in the game? Sets size and how light it must be | Mascota (2 to 4 studs) · Montura (8 to 12) · Enemigo común (5 to 8, many at once) · Jefe (20 to 40) |

Example, "un zorro de 3 colas" → Qué: *Espíritu de fuego*, tails that end in flames, calm and elegant · *Guardián de hielo*,
crystals on the back, heavy paws · *Sombra del vacío*, thin, dark, glowing cracks · *Cachorro travieso*, big head, huge tails.
The three tails are already decided: do not ask about them. If they pick the fire spirit, the element is answered too.

The options are ideas, not limits: whatever they type in "Other" wins. "Elige tú" means take your recommendation. "Simple" or
"pocos detalles" means few colours and little or no pattern, at any quality.

Choose the rest yourself and say in one line what you chose. If Ultra is picked for something that appears many times or has to
fight, say once that Alto looks almost the same from a few steps away and runs much better; then do what they say.
Any effects → follow `voxel-creatures-vfx` (Cubos con stud = `cubes`, Lisos = `soft`, Mezcla = `mix`). Without the question
tool, ask the same as a short numbered list.

| quality | cubes on the longest side | looks like | triangles (dragon example) |
|---|---|---|---|
| Bajo / low | 24 | big blocks, only the silhouette | 2,000 |
| Normal | 40 | classic blocky pet | 5,000 |
| Medio / medium | 64 | face and claws readable | 12,500 |
| Alto / high | 100 | defined, good for bosses | 28,000 |
| Ultra | 180 | tiny cubes, very defined | 83,000 |

`examples/qualities.png` shows the same dragon at all five: send it if the user is unsure. Suggest low or normal for
things that appear many at a time, high or ultra for a boss or a showcase.

## 2. Design

Needs Blender 4.2+ (`C:\Program Files\Blender Foundation\Blender X.Y\blender.exe`; nothing else to install).
Read `references/api.md`, then open the closest example: `examples/glaciar.py` (boss with wings, jaw, crystals),
`examples/espada.py` (weapon) or `examples/cofre.py` (object with a moving lid). Write `<name>.py` in the user's folder.

- **Original designs only.** A picture or link from someone else is a reference for quality and mood. Give ours another
  silhouette, features and palette. Never rebuild someone's model or a trademarked character.
- **Silhouette first.** 2 or 3 overlapping masses for a torso, thick limbs, a big head, 3 to 5 signature features.
- **The head sells it.** Glowing eyes under heavy brows that drop towards the nose, open jaw, teeth, horns. Add eyes
  AFTER the brows, or the brow eats them at low quality.
- **Palette:** main, dark, light, one contrast (belly), claw/tooth, mouth, and ONE glow. Keep every channel mix above
  about 45/255: on near-black the studs cannot be seen.
- **Detail by level.** Anything thinner than a cube is thickened to one cube, so at low quality a row of teeth turns
  into a white block. Give small repeated details `minq='medium'` or `'high'` and keep one big version for all levels.
- **Patterns last:** blotches, gradient, stripes, veins, edges. Keep them off the face with `skip=`. Glow is an accent:
  under 10% of the surface.
- **Bones:** one chain per limb, neck, tail and wing, plus Head and Jaw. Limbs start inside the body.
  Objects: one bone per moving part, its head at the hinge. **Use the names in `references/animation.md`**: the
  animations find the bones by name.
- **Effect points** (`Mouth`, `Core`, `Tail`...): add them even without VFX, so effects can be added later.
- Size in studs: an avatar is 5 tall. Small pet 2 to 4, mount 8 to 12, boss 20 to 40.

## 3. Build and look

    blender -b --factory-startup -P <skill>/scripts/build.py -- <name>.py --quality <q> --pose

Open `<Name>_sheet.png` and `<Name>_head.png` and judge them. Fix and repeat (2 to 4 rounds is normal):

- Is it unmistakably that creature at thumbnail size? Do the eyes show from the front?
- Does anything read as something else (a second face, a moustache, a letter)? Any glowing blob or stray specks?
- In the test pose, do joints stay closed?
- Report: 0 loose groups, and a triangle count that fits its use ("Keep it light").

Never show a model you have not looked at. Send the sheet, say what you chose, ask what to change.

## Keep it light (lag)

Measured with the Ultra dragon: what costs is an animated model with many triangles (its shadow draws every one about four more
times), then one emitter per bone, then anything that changes size or glow on every frame. The scripts already deal with it:
only the biggest colours cast a shadow, the cubes do not collide (a plain `Hitbox` does), bones move less often far away or out
of sight, eight bones carry the aura, and `VoxelVFX` lowers the attribute `Detail` (1, 0.6, 0.3) on a computer that falls under
48 fps and raises it again when there is room. `AutoDetail` = false keeps everything on.

| in the game | quality | triangles at once, all together |
|---|---|---|
| crowd, phones | Bajo or Normal | under 30,000 |
| pets, common enemies | Normal or Medio | under 60,000 |
| boss in a fight | Alto | one, about 30,000 |
| showcase, cutscene | Ultra | one, about 80,000 |

These budgets are a rule of thumb, not a measurement: only the dragon was measured, on one computer. When you change the
scripts, measure before and after in a playtest with `Stats` (`RenderCPUFrameTime`, `ShadowsTriangleCount`, worst frame) and
the same camera. Do not take the model out of the Workspace and back in the middle: its scripts restart.

## 4. Export, animate, import

Same command with `--export --anims <list>` (`all`, `none`, or some of `idle,walk,run,fly,breath,roar,slam,bite,float`):
writes `<Name>.fbx` and `<Name>_setup.luau`, which also installs the animations. Details, attributes and how to add a
new animation: `references/animation.md`. Importing: `references/roblox.md`.
Tell the user plainly what was tested in Studio and what was not.

## 5. Sound

Asked for "con sonido" or "con SFX": once the model works, follow `voxel-creatures-sfx` without asking again. Not
mentioned: when the model is finished, ask once "¿Le agrego SFX al dragón?" (name the thing). Do not add it to the first
questions.

## Files

- `scripts/build.py` build, report, renders, export; `--compare` renders all five qualities.
- `scripts/VoxelAnim.client.luau` the animations. `scripts/demo.server.luau` plays them all in a loop, to show them.
- `scripts/make_tool.luau` puts an item in the player's hand (see `voxel-items`).
- `scripts/voxkit.py` the engine. `scripts/setup_template.luau` the Studio setup. `scripts/make_texture.py` redraws the studs.

---
name: voxel-objects
description: Build voxel objects and props for Roblox out of small stud-textured cubes - chests, doors, portals, furniture, statues, crystals, trees, machines, signs, cars and other vehicles - with optional opening lids and doors, VFX and SFX. Use when the user asks for a voxel object, prop, chest, decoration or vehicle for Roblox, says "hazme un cofre", "un objeto", "un carro de cubos", or runs /voxel-objects. For weapons and things held in the hand use voxel-items; for living things use voxel-creatures.
---

# Voxel Objects

Things that stand in the world. Same engine as `voxel-creatures`: **read `../voxel-creatures/SKILL.md` for the rules of
design, building and checking, and use its scripts.** Only what is different is here. Reply in the user's language.

## Ask first (`AskUserQuestion`, one call, skip what the request answers, recommendation first)

| header | question | options |
|---|---|---|
| Qué | which one? Four concrete ideas for what they said ("un cofre" → pirate, royal, cursed, ice) | 3 or 4, one line on the look of each |
| Calidad | how many cubes? | Bajo · Normal · Alto · Ultra; say that Medio exists and can be typed |
| Efectos | what should the effects look like? | Cubos con stud (every particle is a little Roblox block) · Lisos (smooth glow, mist, trails, no cubes) · Mezcla · Sin efectos |
| Movimiento | does it move? | for this thing: Abrir y cerrar · Flota y gira · Quieto |

With effects and no element in the request, ask it in a second call together with the palette.
Suggest low or normal for decoration that repeats, high or ultra for the centre of a room.

## Design

- Start from `../voxel-creatures/examples/cofre.py`. Few big masses, then frame, bands and one focal point.
- Scale against a 5-stud avatar: door 8 tall, chest 3 to 4, table 3, car 14 to 18 long.
- One bone per moving part, its head at the hinge. Model lids and doors **open** and say how they shut:
  `ANIM = {'closed': {'Lid': (-38, 0, 0)}}` (`../voxel-creatures/references/animation.md`). The attribute `Open` moves them.
- Something inside an open object (gold, light) sells it. `effect_point('Core', ...)` goes there.
- Vehicles: one bone per wheel with its head at the axle (`Wheel_FL`, `Wheel_FR`, `Wheel_BL`, `Wheel_BR`), facing -Y, seats
  cut out with `kind='cut'`. No real brands or models.

## Build and install

`--anims idle` for lids and doors (they rattle and open), `float` for things that hover, `none` for still ones. Then the
normal import and setup. With VFX build with `voxel-creatures-vfx`; an open chest shows the full aura.
Collisions: the setup adds one box, `Hitbox`, around the whole thing and the cubes do not collide. For anything with a way
through or a place to sit (door, portal, arch, car) set its `CanCollide` to false and add simple invisible parts.

## Sound

Asked for ("un carro con sonido") → follow `voxel-creatures-sfx`. Not mentioned → when it is finished ask once: "¿Le
agrego SFX al carro?". A chest needs `hold` = 0 in its bank.

## Not done yet

Vehicles come out as a model with separate wheels: **turning wheels, driving and an engine that rises with speed do not
exist yet.** Say so before building one, and offer to make them with the first car. Lids, doors and floating are in the
animation script.

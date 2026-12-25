---
name: voxel
description: Menu for the voxel skills for Roblox. Use when the user runs /voxel, or wants something voxel without saying what kind of thing it is. Asks what they want and opens the right skill - voxel-creatures, voxel-items, voxel-objects, voxel-creatures-vfx or voxel-creatures-sfx.
---

# Voxel

A door to the others. Reply in the user's language.

1. If the request already says what it is, open that skill with no question:

   | it is | skill |
   |---|---|
   | alive: creature, pet, boss, character | `voxel-creatures` |
   | held or picked up: weapon, tool, potion, coin | `voxel-items` |
   | stands in the world: chest, door, furniture, vehicle | `voxel-objects` |
   | an existing model that needs effects | `voxel-creatures-vfx` |
   | an existing model that needs sound | `voxel-creatures-sfx` |

2. If not, ask ONE question with `AskUserQuestion`: "¿Qué hacemos?" → Criatura · Ítem o arma · Objeto o vehículo · Mejorar uno
   que ya tengo (efectos o sonido). Then follow that skill, which asks the rest (which one, quality,
   effects in studded cubes or smooth, animations).

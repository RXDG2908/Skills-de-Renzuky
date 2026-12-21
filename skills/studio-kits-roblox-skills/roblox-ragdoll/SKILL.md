---
name: roblox-ragdoll
description: Makes Roblox characters go limp and get up again, on the new AnimationConstraint avatar joints and old Motor6D rigs. Use when making ragdolls, knockdowns, stuns, knockback and death effects, or when a ragdoll script stopped working, falls apart, jitters, or the character doesn't get up.
---

# Ragdolls

## Steps

1. Look at a real character in the running game: are its joints `AnimationConstraint` or `Motor6D`? Don't guess from the code.
2. Put `scripts/Ragdoll.luau` in ReplicatedStorage. Call `Ragdoll.client()` once in a LocalScript, and `Ragdoll.start(character, seconds, push)` on the server.
3. If an old ragdoll script exists, remove it first. Two of them fight over the same joints.
4. For deaths, `Ragdoll.onDeath(character)` on every `CharacterAdded`.
5. Let the server decide who gets knocked down. A client may ask, the server checks distance and cooldown.

## Traps

- New avatars already have ball sockets with limits. Only switch off the `AnimationConstraint`s. Sockets you add yourself fight with them.
- Leave the joint called `Root` (`RootJoint` on R6) on, so the character gets up where it lies.
- A player's character is controlled by their device. Changing the Humanoid state on the server does nothing.
- An NPC near a player may be controlled by that player's device too, and then never gets up. Give it to the server while it's limp.
- Limbs normally don't collide. Turn `CanCollide` on while limp, and put the old values back after.
- `BreakJointsOnDeath` has to be off before the character dies.

## Done when

- A player and an NPC standing next to that player both fell, stayed in one piece, and got up at the same height as before.
- It was seen from a second client, not only by the one who fell.

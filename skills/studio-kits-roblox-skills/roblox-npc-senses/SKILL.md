---
name: roblox-npc-senses
description: Adds believable NPC sight and hearing to Roblox games, with a detection meter instead of instant spotting. Use when building guards, police, monsters, residents, stealth, horror or hide and seek, or when NPCs notice players unfairly.
---

# NPC senses

## Steps

1. Use `scripts/Senses.luau` on the server. Give each NPC a range, a notice time and callbacks:

```lua
local guard = Senses.new(workspace.Guard, {
	range = 60,
	noticeTime = 0.8,
	onSuspicious = function(character, position) end,
	onNoticed = function(character, position) end,
	onLost = function(character, lastPosition) end,
	onHeard = function(position, strength) end,
})
guard:start(getCharacters)
Senses.makeNoise(position, 40)
```

2. Give every stage something to see and hear: looking up, walking over, a shout. Players forgive being caught when they saw it coming.
3. Keep "heard something" apart from "saw you". A noise should send the NPC to look, not give the player away.
4. Make crouching and cover matter with the `Visibility` attribute on the character.
5. Tune by measuring the seconds until noticed at 5, 15, 30 and 60 studs, from the front and the side.

## Traps

- Test point blank and directly above or below. Narrow view cones miss a player who touches the NPC.
- Cast the ray from the NPC's head and ignore its own body, or it blocks its own view.
- One ray to the chest makes a visible head invisible. Sample several points.
- After losing a player, go to the last place they were seen, not to where they are now.
- Give every NPC its own random timing. A group that turns together looks like robots.

## Done when

- The measured notice times match what the user wants, and hiding works every time.

---
name: roblox-rounds
description: Builds and fixes round systems in Roblox, from waiting for players and the countdown to eliminations, the ending and the next round. Use when making a round or match based game, or when a round never ends, ends at once, skips the intermission, or breaks when someone leaves, dies or joins late.
---

# Rounds

## Steps

1. Write down the rules first: players needed, length, one life or more, what ends the round, and what happens to people who join late.
2. Copy `scripts/Rounds.luau` into ServerScriptService and fill in `onStart` and `onEnd`:

```lua
local rounds = Rounds.new({ minPlayers = 2, intermission = 15, length = 180, state = stateFolder, onStart = start, onEnd = finish })
rounds:run()
```

3. Co-op game: `endWhenAlive = 0`. Goal reached: `rounds:finish("escaped")`. People in a menu: `canPlay`.
4. Show the countdown from the attributes `Phase` and `EndsAt` on the state folder, with `workspace:GetServerTimeNow()`. Don't send a remote every second.
5. If the game has its own round script that mostly works, fix that one. Go through the traps below instead of replacing it.

## Traps

- Every list of players goes stale. Remove people when they leave, or the round waits for someone who is gone.
- "One player left" is true from the first second when you test alone.
- Someone who respawns in the lobby is not back in the round. Keep the alive list yourself, don't count characters.
- Falling out of the map doesn't always fire `Died`. Watch `CharacterRemoving` too.
- If `onStart` respawns people, start watching for deaths after it, or everyone is out at once.
- One error in your reward code stops a plain `while true` loop for the whole server.

## Done when

- It was played with two test players: one who dies, one who leaves in the middle, one round that runs out of time, and one alone if that's allowed.
- The next round starts by itself after each of those.

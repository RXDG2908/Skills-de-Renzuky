---
name: roblox-leak-hunt
description: Finds Roblox memory leaks and things that pile up over time. Use when a game gets slower the longer it runs, when lag appears after many respawns or rounds, or after adding code that runs per player, per character or per round.
---

# Leak hunt

## Steps

1. Pick the action that repeats: a respawn, a round, opening a menu, spawning an NPC.
2. Repeat it and count what stays behind with `scripts/LeakWatch.luau`:

```lua
print(LeakWatch.report(LeakWatch.run(function()
	player:LoadCharacterAsync()
end, { rounds = 5, settle = 1.5 })))
```

3. Run it on the server and on a client. Each has its own leaks.
4. For everything that grows every time, find where it is created and what should remove it.
5. If nothing piles up but memory still climbs, look for connections: a per-frame or per-character `Connect` that is never disconnected.
6. Fix one, run the same test again, and compare.

## Traps

- Destroying an instance disconnects its own events, but not your `RunService` or `Players` connections. Keep those and disconnect them.
- A table with players as keys keeps them in memory. Clear it in `PlayerRemoving`.
- `task.spawn(function() while true do` inside `CharacterAdded` adds one more loop per respawn. Stop it when the character is gone.
- One repeat growing is normal, because caches fill up. Growth in every round is a leak.
- Script memory goes up and down by itself. Trust the instance counts first.

## Done when

- The same run reports that nothing piles up, with the numbers from before and after.

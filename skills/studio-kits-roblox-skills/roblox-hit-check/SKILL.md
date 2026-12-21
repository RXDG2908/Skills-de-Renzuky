---
name: roblox-hit-check
description: Checks on the server that a hit reported by a client could really have happened, with range, angle, walls, rate limit and lag rewind. Use when a combat game has melee or hitscan hits, when client hitboxes feel good but players cheat, or when server hitboxes feel laggy.
---

# Hit check

Client hitboxes feel good but a cheater can claim any hit. Server hitboxes are honest but late. The middle way: the client says "I hit X", and the server checks if that could be true, using where X was a moment ago.

## Steps

1. Put `scripts/HitCheck.luau` in ServerScriptService. Make one checker with the numbers of your weapon:

```lua
local checker = HitCheck.new({ maxRange = 12, maxAngle = 70, perSecond = 4, rewind = 0.4 })
for _, player in Players:GetPlayers() do checker:track(player) end
Players.PlayerAdded:Connect(function(player) checker:track(player) end)
```

2. The client sends only which character it hit. Check the remote first (see the roblox-secure-remotes skill), then ask the checker:

```lua
local ok, reason = checker:validate(player, targetCharacter)
if ok then
	-- damage, on the server, with the server's own numbers
end
```

3. `reason` is one of "not a character", "dead", "too fast", "too far", "behind you", "wall". Log it for yourself. Do not send it to the client.
4. The checker remembers where each tracked character was in the last moments. It moves the target back by the attacker's ping (never more than `rewind`) and measures from there. The attacker stays at the server position.
5. Set `maxRange` to your weapon's real reach. The checker adds `lagAllowance` (2 studs) on top, so do not add more yourself.
6. If the client sends a time, use `now = function() return workspace:GetServerTimeNow() end` and pass it as the third value. It can only reach back as far as the ping allows.
7. Run the spec in `tests/HitCheck.spec.luau`, then try to cheat your own game: hit from far away, through a wall, from behind, and 50 times a second.

## Traps

- Trust nothing from the client, but expect lag. Too strict a check is as bad as none: honest players with 200 ms ping must still land hits.
- Do not use the client's position or its aim. Only the server's copy of the characters counts.
- Rewinding more than about 0.4 seconds lets a laggy player shoot you behind a corner long after you hid. Keep `rewind` small.
- The angle uses the root part's look direction. If your game has free aiming, raise `maxAngle` or check the aim in your own code.
- Hits on fast things (a sprinting target at 100 ms ping) are judged on the rewound spot. That is the point. Tell players about it.
- `track` keeps about 90 samples per character. If you run it on a faster loop, raise `maxSamples` so the buffer still covers `rewind`.
- Players that left must be forgotten. `track` does this on PlayerRemoving. If you call `record` yourself, call `forget` too.
- The wall ray ignores both characters. Thin or transparent parts that should not block shots need a `wallParams` filter (or a collision group).
- This does not stop an exploiter who stands next to you and hits you with a real, legal hit. It also does not check cooldowns of your own weapons.

## Done when

- The spec passes in Studio.
- Cheating attempts from step 7 are refused and logged, and normal fights, also with high ping, still work.
- `checker:size()` is back to zeros after everyone leaves.

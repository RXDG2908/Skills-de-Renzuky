---
name: roblox-anim-check
description: Plays custom Roblox animations so they are not overridden by the default Animate script, and audits tracks, priorities and track pile-up. Use when a custom animation does not play, plays mixed with walking, loses to idle or run, or when you see the 256 animation tracks warning.
---

# Animation check

A custom animation that "does nothing" nearly always has one of a few causes. This skill plays animations the safe way and shows what is really playing.

## Steps

1. Make one player per character and play through it (put `scripts/AnimPlayer.luau` where your code can require it):

```lua
local player = AnimPlayer.new(character)
local track = player:play("rbxassetid://123", { priority = Enum.AnimationPriority.Action, looped = true })
player:stop("rbxassetid://123", 0.2)
```

It loads each id once through the Animator, sets the priority before `Play`, and reuses the track on the next call. `player:destroy()` stops and removes everything. It also destroys itself when the character is removed, so make a new one after a respawn.

2. When an animation looks wrong, run `print(AnimPlayer.audit(character).warnings)` while it plays. It lists every playing track (name, id, priority, weight, speed, looped) and warns about:
   - a custom track with the same or a lower priority than a default Animate track that is playing,
   - too many tracks (default limit 50; pass `{ maxTracks = n, loadedCount = player:loadedCount() }`),
   - a Humanoid with no Animator.
3. Fix what it says, then play again and read the audit again.

## The real causes

- **Priority.** When two tracks move the same joint, the higher priority wins. The order, lowest first, is Core, Idle, Movement, Action, Action2, Action3, Action4. The default Animate script plays walk, run and idle at the low end. Equal priorities blend by weight, so your animation looks mixed. Use `Action` or higher for things that must show.
- **Priority set in code "does not work".** It works on the track, not on the Animation object, and it must be set on the track you play. The priority saved inside the published animation is only the default. `AnimPlayer` sets it on the track every time.
- **Owner.** In a live game the animation must be owned by the game owner (or the group that owns the game). Someone else's animation fails to load or play. Studio can hide this because the Studio user is often the owner. Test in a live server.
- **Who plays it.** Play the local player's animations on the client, so it feels instant and replicates to everyone. An animation played only on a server Animator also replicates, but with a delay. For NPCs, play on the server, and make sure the NPC has an Animator (the module adds one if missing).
- **Pile-up.** Each `LoadAnimation` makes a new track, and Roblox warns near 256 loaded tracks. Do not load inside a loop or on every click. Reuse the track.
- **Deprecated.** `Humanoid:LoadAnimation` is deprecated. Use `Animator:LoadAnimation`. The audit cannot see who loaded a track, so search your code for `Humanoid:LoadAnimation` yourself.
- **Overridden by Animate.** If you cannot win with priority, copy the Animate script into StarterCharacterScripts and change its animation ids, or disable the part you replace. Do not fight it every frame.

## Traps

- A track can be playing with weight 0. `audit` ignores a default track with no weight.
- `GetPlayingAnimationTracks` shows only tracks that play now, not tracks that are loaded and stopped.
- The module's default priority is `Action`, not Roblox's default `Core`.

## Done when

- `AnimPlayer.audit` prints no warnings while your animation plays, and you saw it in a live test server, not only in Studio.
- `loadedCount` stays small after playing the same animation many times and after respawning.
- Tests: `tests/AnimPlayer.spec.luau` (needs Studio).

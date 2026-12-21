---
name: roblox-play-test
description: Play-tests a Roblox game through a Studio connection and proves results with numbers. Use when the user asks to test, verify or check that something works in game, or after any change to gameplay, NPCs, physics or multiplayer.
---

# Play-testing with proof

"It should work" is not a result. Measure something before and after.

## Steps

1. Write down what must be true, with numbers: "the officer reaches the door within 12 s", "the bar is full after 0.4 s".
2. Trigger it the way a player would: real input, the real remote, the real button. Calling an inner function skips the part that usually breaks.
3. Sample the value over time and look at the whole run. One reading at the end hides jitter, delays and wrong order.
4. Repeat with the awkward cases: directly next to it, very far away, twice in the same frame, while dying, while leaving, with the thing already used.
5. For sounds, check that the Sound exists and `IsPlaying` at that moment. For UI, read `AbsolutePosition` and `AbsoluteSize` while it is on screen.
6. Read the Output window for errors, including ones that were there before.

## Two players

Start a local server with two clients in Studio. Check each thing on both clients and the server, because each of them can be right while the others are wrong. If you simulated the second player, say so.

## Traps

- Edit mode and play mode are separate copies. Stop the play test before editing, and don't stop one you didn't start without asking.
- Far from the player, parts may not be loaded on the client and NPCs may be asleep. Stand close to what you test.
- A black or frozen screenshot usually means the Studio window is minimised or the display is asleep.
- `Humanoid:MoveTo` gives up after 8 seconds. Long walks need it again.
- Clean up test dummies, loops and changed settings, or the next test measures them.

## Done when

- Every statement from step 1 has a measured number.
- You say plainly what was not tested, such as real phones or real lag.

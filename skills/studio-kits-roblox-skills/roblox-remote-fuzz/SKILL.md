---
name: roblox-remote-fuzz
description: Attacks your own RemoteEvents and RemoteFunctions in a Studio play test with NaN, huge numbers, broken text, odd tables and a burst of calls, then reports server errors and changed player values. Use when you added or changed a remote, before you publish, or after reading remotes with roblox-secure-remotes and wanting proof. Proves remotes in a running game. To write the checks themselves, use roblox-secure-remotes.
---

# Remote fuzz

`roblox-secure-remotes` teaches you to read a remote and guard it. This skill **tests** it. A fuzzer is a program that sends strange input on purpose. It fires hostile values at every remote and tells you what the server did: which errors it raised, and which player values (cash, level, tools) changed.

It has two halves:

- `scripts/RemoteFuzz.luau` runs on a **client** and fires the calls.
- `scripts/FuzzWatch.luau` runs on the **server**, records errors and compares player values before and after each group of calls, and prints the report.
- `scripts/FuzzDemo.luau` is a weak remote and a guarded remote, to check that the tool works.

Use a **test place** and never a live server. The tool refuses to start outside Studio. It will break your game state on purpose.

## Steps

1. Put `FuzzWatch` in ServerScriptService and `RemoteFuzz` in ReplicatedStorage. In a Script on the server:

```lua
require(script.Parent.FuzzWatch).start({
	beforeGroup = function(player) player.leaderstats.Cash.Value = 100 end, -- put test state back before each group
})
```

2. For each remote, write down one call that works, for example `{ "Sword", 1 }`. Without it the fuzzer can only guess arguments, and most remotes reject a guess before any real code runs. With it, each hostile value replaces one argument at a time, which reaches the code behind your type checks.
3. In a LocalScript (StarterPlayerScripts), or the command bar while it is set to the client view in the Test tab:

```lua
local Fuzz = require(game.ReplicatedStorage.RemoteFuzz)
Fuzz.run({
	ignore = { "Chat" },                      -- names, paths ("Folder.Remote"), folders, or "Prefix*"
	samples = { Buy = { { "Sword", 1 } } },   -- working calls, by remote name or full path
})
```

4. Press **Play** (not Run: Run has no client). Wait. It sends about 15 to 30 calls per second, so 20 remotes take a few minutes. The report appears in the Output window of both server and client.
5. Read the report:
   - **PROBLEMS**: a hostile value raised an error (with file and line) or changed a player value. Fix these first.
   - **CHECK BY HAND**: values that changed after a valid call or the burst of 200. A purchase that costs cash is fine. Cash that drops 200 times or goes below zero is not.
   - **NO FINDINGS**: nothing raised an error and nothing changed. This is not proof that the remote is safe.
6. Fix with `roblox-secure-remotes`, run again with another `seed` and keep the same samples.

## What it sends

nil, NaN, infinity and minus infinity, 1e308 and 2^63, negative numbers, zero and -0, an empty string, 100000 characters, text that is not valid UTF-8, null bytes, tables 100 deep, tables with 5000 entries, odd keys (negative, sparse, a table that holds itself), workspace, the player, another player's character, a part only the client has, Vector3/CFrame with NaN, extra arguments, missing arguments, and a burst of 200 calls with no pause. Random parts use `seed`, so a run can be repeated.

## Options

`roots` (default ReplicatedStorage), `ignore`, `samples`, `seed`, `perSecond` (60), `timeout` (3 s for a RemoteFunction answer), `burst` (200), `settle` (0.15 s after each group, so server errors can arrive), `maxArgs` (3), `instances` (your own list of `{ label, value }`).

## Traps

- A RemoteFunction that does not answer within the timeout is listed as "NO ANSWER". That is a finding: one hostile call can hang the handler.
- If your anti-cheat kicks players, the test ends when it kicks you. Turn the kick off in the test place or ignore that remote.
- A value that stays broken (cash NaN) hides every change after it. That is why `beforeGroup` should reset your test state.
- Errors are matched to a group by time. A slow handler can show its error under the next group. Read the value shown with it as a hint, not a proof.
- Some hostile values cannot be sent. The client refuses them (a table that holds itself). The client summary counts these as "failed". That is not a server bug.
- The fuzzer does not know your game rules. A remote that quietly accepts `-1` and does something wrong, without an error or a changed leaderstat, will not show up. Add the values you care about with `extra = function(player) ... end` in `FuzzWatch.start`.

## Done when

- Every remote under your folders was either fuzzed with a sample call or listed in `ignore` with a reason.
- PROBLEMS is empty, and each CHECK BY HAND line was read and explained.
- You ran `scripts/FuzzDemo.luau` once and saw `WeakBuy` reported and `GuardedBuy` not reported, so you know the tool works in your Studio.

## Check the tool itself

In a test place: server Script `require(script.Parent.FuzzDemo).setup()` (FuzzDemo and FuzzWatch next to it), and a client LocalScript:

```lua
task.wait(3)
require(game.ReplicatedStorage.RemoteFuzz).run({
	samples = { WeakBuy = { { "Sword", 1 } }, GuardedBuy = { { "Sword", 1 } } },
})
```

Expect PROBLEMS for `ReplicatedStorage.WeakBuy`: an error with a nil or text argument, and `leaderstats.Cash` changed to a huge number, NaN or minus infinity. `GuardedBuy` has no problems. It may appear under CHECK BY HAND because the burst buys one sword.

## Honest limits

- It cannot find a bug that needs a state it cannot reach: a remote that works only after another remote, only near an object, or only at night.
- It only sees what leaderstats, attributes, Backpack tool count and your `extra` function show. Changes in other places are not seen.
- Remotes are not guaranteed to arrive in order across different remote objects, so attribution of an error to a value is approximate.
- It does not measure server load. A burst of 200 is a smoke test, not a stress test.
- It tests the server's answer to a bad client. It does not stop an exploiter, and it does not test Roblox's own remotes such as chat.
- The unit tests cover the value list, calls, rate limit, ignore list, diff and report. The firing loop itself needs a real play test.

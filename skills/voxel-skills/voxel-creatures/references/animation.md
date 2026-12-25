# Animations

`--export --anims all` (or a list) puts `VoxelAnim`, a client script, inside the model. It moves the bones with code on
each player's computer: nothing to upload, no animation ids, works for whoever owns the place. The server only sets
attributes on the model:

| attribute | does | needs `--anims` |
|---|---|---|
| nothing | AFK: breathes, looks around, wings flutter and now and then beat hard, tail waves | idle |
| `Anim` = "Auto" (default) | walks or runs by how fast the model moves, feet matched to the floor | walk, run |
| `Anim` = "Idle", "Walk", "Run", "Fly" | forces one. `FlyLift` = how high it hovers, as a part of its height (0.3) | fly |
| `Breath` = true / false | 0.95 s rearing back, then the neck strikes low, sweeps and shakes | breath |
| `Roar`, `Slam`, `Bite` = `workspace:GetServerTimeNow()` | play once, any new value plays it again. The slam lands at 0.8 s | roar, slam, bite |
| `Open` = true / false | lids and doors | a design with `ANIM` |
| `Animate` = false | hands the bones back, for your own Animator tracks | |
| nothing | weapons and pickups hover and turn (not part of `all`) | float |

```lua
local dragon = workspace.Glaciar
dragon:SetAttribute("Breath", true)
task.wait(0.95) -- the strike: start the damage here, on the server
task.wait(3)
dragon:SetAttribute("Breath", false)
```

Only the root part is anchored. Move the model with `PivotTo` or a tween on `PrimaryPart` and it walks by itself.

## Bone names it recognises

`Hips`, `Chest` or `Spine…`, `Neck1..n`, `Head…`, `Jaw…`, `Wing1..3_L/_R` (1 at the shoulder), `Tail1..n`, `Tentacle…`,
`Cape…`, `Ear…`, and limbs as pairs `ArmUpper/ArmLower`, `Thigh/Shin`, with `_L` / `_R`. A lower bone that ends near the
floor is a leg and its foot gets planted; any other is an arm and swings. Several heads: `Head1`, `Neck1_2`... Other names
stay still. The bone must end (tail) at the sole of the foot.

Lids and doors: model them open and say in the design how to turn each bone shut, in degrees as seen in Roblox
(pitch, yaw, roll; + pitch raises the front): `ANIM = {'closed': {'Lid': (-38, 0, 0)}}`. Closed chests rattle now and then.

## Adding or changing an animation

Edit a copy of `VoxelAnim.client.luau` for one model, or the skill's file for all. Every animation only adds degrees and
studs in `step()`: `add(list, pitch, yaw, roll)`, `addNeck`, `addWings(level, lift, sweep)`, `move(hips, offset)`; legs
follow. A one-shot: add its name to the `started` loop, shape it with `envelope(t, rise, total, fall)`, and add it to
`ANIMS` in `build.py`. Keep offsets as parts of `H` (the height), so it works at every size.

Wing sections 2 and 3 may only fold down or back from rest. Lifting them opens gaps in the membrane.

## Check it in Studio

Insert `demo.server.luau` (replace `@NAME@`) in ServerScriptService and press Play. For captures, hold the camera with a
client script bound at `Enum.RenderPriority.Last.Value`: `screen_capture` with a camera position moves it for one instant
and Roblox pauses particles the camera was not seeing. Look for gaps between wing sections, feet that slide or sink, and
errors in the console. Remove the test scripts afterwards.

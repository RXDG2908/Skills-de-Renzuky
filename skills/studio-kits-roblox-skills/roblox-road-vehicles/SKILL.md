---
name: roblox-road-vehicles
description: Makes Roblox cars drive along roads smoothly by script, such as police, taxis, buses and traffic. Use when vehicles should follow roads or routes by themselves, when scripted cars jitter, cut corners or turn like robots, or when they look different for each player.
---

# Vehicles that follow roads

For scripted traffic, skip physics. Work out the whole drive once, then show it.

## Steps

1. Describe the roads with `scripts/RoadNet.luau`: named corners and the roads between them.
2. Find a route and build the drive with `scripts/Drive.luau`:

```lua
local points = net:route(from, to, { facing = car:GetPivot().LookVector })
local drive = Drive.build(points, { lane = 7, cruise = 45, seed = 1 })
car:PivotTo((Drive.sample(drive, seconds)))
```

3. Multiplayer: the server sends the points, the options and `workspace:GetServerTimeNow()` once. Every client moves its own copy each frame. The same input gives the same drive.
4. Add life: body roll in bends, a nose dip when braking, a little drift in the lane, and different seeds.
5. Arrive before the action. If sirens start a countdown, build the drive first and use `drive.duration`.

## Traps

- Turning on the spot is the first thing players notice. Pass `facing`, so the route goes round the block.
- Keep an invisible collider on the server if players must bump into a parked car.
- Anchor the model and set its pivot at the bottom centre, facing forwards.
- Don't let a car vanish in view. Drive it away until every player is far off.
- Test four or five vehicles at once. Limits on how many exist often fail silently.

## Done when

- A full drive was watched from the kerb and measured: no jump bigger than the top speed allows, on two clients at the same time.

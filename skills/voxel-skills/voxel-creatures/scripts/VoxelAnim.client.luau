-- Procedural animation for one voxel model. Runs on each player's computer; the server only sets attributes on the model:
--   Anim    "Auto" (default: idle, walk or run by how fast the model moves), "Idle", "Walk", "Run", "Fly"
--   Breath  true / false            rears back for 0.95 s, strikes forward and sweeps while it is true
--   Roar, Slam, Bite                one-shots: set them to workspace:GetServerTimeNow(), any new value plays it again
--   Open    true / false            objects with a lid or door
--   Animate false                   stops this script, for example to play your own Animator tracks
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

--@RIG@
local CHARGE = 0.95 -- seconds from Breath = true to the strike (VoxelVFX uses the same number)
local FAR = 400 -- studs from the camera at which it stops moving

local model = script.Parent
-- the model may still be arriving from the server when this starts: wait until it stops growing
local count = -1
while count ~= #model:GetDescendants() or not model:FindFirstChildWhichIsA("Bone", true) do
	count = #model:GetDescendants()
	task.wait(0.3)
end
local root = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
local rad, sin, cos, pi = math.rad, math.sin, math.cos, math.pi

-- ---------- the skeleton, measured at rest and seen from the root part (-Z forward, +Y up, -X left) ----------
local order, info = {}, {}
local necks, heads, jaws, chests, hips, sways, wings, legs, arms, closers = {}, {}, {}, {}, {}, {}, {}, {}, {}, {}
local H, builtScale = 1, 0

local function sideOf(name: string): number
	return if string.sub(name, -2) == "_L" then -1 elseif string.sub(name, -2) == "_R" then 1 else 0
end

local function partner(name: string): string?
	if string.find(name, "Upper") then
		return (string.gsub(name, "Upper", "Lower"))
	elseif string.find(name, "Thigh") then
		return (string.gsub(name, "Thigh", "Shin"))
	end
	return nil
end

local function measure()
	for _, list in { order, info, necks, heads, jaws, chests, hips, sways, wings, legs, arms, closers } do
		table.clear(list)
	end
	local scale = model:GetScale()
	builtScale = scale
	H = RIG.height * scale
	local function visit(parent: Instance, up: any)
		for _, b in parent:GetChildren() do
			if b:IsA("Bone") and not info[b.Name] and string.sub(b.Name, 1, 3) ~= "FX_" then
				local rest = root.CFrame:ToObjectSpace(b.WorldCFrame)
				local n = {
					bone = b,
					name = b.Name,
					up = up,
					rest = rest,
					rel = if up then up.rest:ToObjectSpace(rest) else rest,
					side = sideOf(b.Name),
					index = tonumber(string.match(b.Name, "%d+")) or 1,
					rot = Vector3.zero,
					pos = Vector3.zero,
					posed = rest,
				}
				info[b.Name] = n
				table.insert(order, n)
				visit(b, n)
			end
		end
	end
	visit(root, nil)
	for _, n in order do
		local name = n.name
		local low = partner(name)
		if string.find(name, "^Neck") then
			table.insert(necks, n)
		elseif string.find(name, "^Head") then
			table.insert(heads, n)
		elseif string.find(name, "^Jaw") then
			table.insert(jaws, n)
		elseif string.find(name, "^Chest") or string.find(name, "^Spine") then
			table.insert(chests, n)
		elseif string.find(name, "^Hips") then
			table.insert(hips, n)
		elseif string.find(name, "^Wing") then
			table.insert(wings, n)
		elseif string.find(name, "^Tail") or string.find(name, "^Tentacle") or string.find(name, "^Cape") or string.find(name, "^Ear") then
			table.insert(sways, n)
		elseif low and info[low] and RIG.tips[low] then
			local lower, tip = info[low], RIG.tips[low]
			local limb = { upper = n, lower = lower, foot = Vector3.new(tip[1], tip[2], tip[3]) * scale, phase = 0, side = n.side }
			limb.a = (lower.rest.Position - n.rest.Position).Magnitude
			limb.b = (limb.foot - lower.rest.Position).Magnitude
			-- a limb that ends near the floor is a leg and gets planted on it, any other is an arm and swings
			if tip[2] < RIG.height * 0.15 then
				n.ik, lower.ik = true, true
				table.insert(legs, limb)
			else
				table.insert(arms, limb)
			end
		end
		if RIG.closed[name] then
			table.insert(closers, n)
		end
	end
	-- gait: pairs from front to back, each pair half a step apart from the next one (a trot)
	table.sort(legs, function(x, y)
		return if math.abs(x.foot.Z - y.foot.Z) > 0.05 * H then x.foot.Z < y.foot.Z else x.side < y.side
	end)
	local pairsOfLegs = math.ceil(#legs / 2)
	for i, leg in legs do
		local pair = math.floor((i - 1) / 2)
		local right = if leg.side > 0 then 0.5 else 0
		leg.pair = pair
		leg.phase = right + pair * 0.5
		leg.gallop = if pairsOfLegs == 2 then pair * 0.5 + right * 0.24 else leg.phase
	end
end

measure()

-- ---------- helpers ----------
local function add(list: { any }, pitch: number, yaw: number, roll: number)
	local v = Vector3.new(rad(pitch), rad(yaw), rad(roll))
	for _, n in list do
		n.rot += v
	end
end

local function addNeck(pitch: number, yaw: number, roll: number)
	if #necks == 0 then
		add(heads, pitch * 0.4, yaw * 0.6, roll)
		return
	end
	local k = math.max(1, #heads) / #necks
	add(necks, pitch * k, yaw * k, roll * k)
end

local function move(list: { any }, v: Vector3)
	for _, n in list do
		n.pos += v
	end
end

-- wings: lift raises them, sweep pulls them back
local function addWings(level: number, lift: number, sweep: number)
	for _, n in wings do
		if n.index == level then
			n.rot += Vector3.new(0, rad(sweep) * -n.side, rad(lift) * n.side)
		end
	end
end

local function ease(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

local function approach(now: number, goal: number, rate: number, dt: number): number
	return goal + (now - goal) * math.exp(-rate * dt)
end

-- rises during `i`, stays, and falls during the last `o` seconds of `total`
local function envelope(t: number, i: number, total: number, o: number): number
	return if t < 0 or t > total then 0 else ease(t / i) * ease((total - t) / o)
end

-- ---------- what the game asks for ----------
local started = {}
for _, name in { "Roar", "Slam", "Bite" } do
	started[name] = -100
	model:GetAttributeChangedSignal(name):Connect(function()
		if model:GetAttribute(name) and RIG.on[string.lower(name)] then
			started[name] = os.clock()
		end
	end)
end
local breathStart = -100
local breathing = false

local wWalk, wRun, wFly, wCharge, wFire, wOpen = 0, 0, 0, 0, 0, if model:GetAttribute("Open") then 1 else 0
local gait, flap, speedNow, lastPos = 0, 0, 0, root.Position
local seed = math.random() * 100

local function solveLeg(leg: any, target: Vector3)
	local up, low = leg.upper, leg.lower
	local base = up.up.posed * up.rel
	local hip = base.Position
	local d = target - hip
	local dist = math.clamp(d.Magnitude, math.abs(leg.a - leg.b) + 0.01, (leg.a + leg.b) * 0.999)
	local dir = d.Unit
	local foot = hip + dir * dist
	-- the knee keeps bending to the side it bends at rest
	local restDir = (leg.foot - up.rest.Position).Unit
	local k0 = low.rest.Position - up.rest.Position
	local pole = k0 - restDir * k0:Dot(restDir)
	if pole.Magnitude < 0.02 * leg.a then
		pole = Vector3.new(0, 0, if leg.pair == 0 and #legs > 2 then 1 else -1)
	end
	pole -= dir * pole:Dot(dir)
	pole = if pole.Magnitude > 1e-3 then pole.Unit else Vector3.zAxis
	local x = (leg.a * leg.a - leg.b * leg.b + dist * dist) / (2 * dist)
	local knee = hip + dir * x + pole * math.sqrt(math.max(0, leg.a * leg.a - x * x))

	local ru = CFrame.fromRotationBetweenVectors(k0.Unit, (knee - hip).Unit) * up.rest.Rotation
	up.bone.Transform = base.Rotation:Inverse() * ru
	up.posed = CFrame.new(hip) * ru
	local base2 = up.posed * low.rel
	local rl = CFrame.fromRotationBetweenVectors((leg.foot - low.rest.Position).Unit, (foot - knee).Unit) * low.rest.Rotation
	low.bone.Transform = base2.Rotation:Inverse() * rl
	low.posed = CFrame.new(base2.Position) * rl
end

local function step(dt: number)
	local now = os.clock()
	local t = now + seed
	local on = RIG.on

	-- speed of the model itself, so the feet match the floor whatever moves it
	local p = root.Position
	local v = (p - lastPos) * Vector3.new(1, 0, 1) / math.max(dt, 1 / 240)
	lastPos = p
	speedNow = approach(speedNow, math.min(v.Magnitude, H * 6), 8, dt)
	local want = model:GetAttribute("Anim") or "Auto"
	if want == "Auto" then
		want = if speedNow > H * 0.6 then "Run" elseif speedNow > H * 0.03 then "Walk" else "Idle"
	end
	if want == "Run" and not on.run then
		want = "Walk"
	end
	if want == "Walk" and not on.walk then
		want = "Idle"
	end
	wWalk = approach(wWalk, if want == "Walk" then 1 else 0, 6, dt)
	wRun = approach(wRun, if want == "Run" then 1 else 0, 6, dt)
	wFly = approach(wFly, if want == "Fly" and on.fly then 1 else 0, 3, dt)
	local go = math.min(1, wWalk + wRun)
	local runPart = if go > 0.01 then wRun / go else 0

	local breathNow = model:GetAttribute("Breath") == true and on.breath == true
	if breathNow and not breathing then
		breathStart = now
	end
	breathing = breathNow
	local tb = now - breathStart
	if breathing and tb < CHARGE then
		wCharge = math.max(wCharge, ease(tb / (CHARGE * 0.8)))
	else
		wCharge = approach(wCharge, 0, if breathing then 18 else 5, dt)
	end
	wFire = approach(wFire, if breathing and tb >= CHARGE then 1 else 0, if breathing then 16 else 4, dt)
	local ts = tb - CHARGE
	local kick = if breathing and ts > 0 then math.exp(-ts * 4) else 0
	local busy = math.max(wCharge, wFire)

	local tr, tsl, tbi = now - started.Roar, now - started.Slam, now - started.Bite
	local roar = envelope(tr, 0.35, 2.2, 0.6)
	local rear = if tsl < 0.6 then ease(tsl / 0.6) elseif tsl < 0.8 then 1 - ((tsl - 0.6) / 0.2) ^ 2 else 0
	local crouch = if tsl >= 0.8 then envelope(tsl - 0.8, 0.02, 0.6, 0.58) else 0
	if tsl < 0 or tsl > 1.5 then
		rear, crouch = 0, 0
	end
	local pull = envelope(tbi, 0.22, 0.34, 0.12)
	local snap = envelope(tbi - 0.24, 0.08, 0.5, 0.36)

	for _, n in order do
		n.rot, n.pos = Vector3.zero, Vector3.zero
	end
	local idle = if on.idle then 1 else 0
	local calm = idle * (1 - busy) * (1 - 0.6 * go)

	-- breathing: the body swells and sinks, the neck follows a little later
	local breathe = sin(t * 1.7)
	move(hips, Vector3.new(0, H * (0.007 * breathe - 0.008) * idle, 0))
	add(chests, 1.6 * breathe * idle, 0, 0)
	addNeck(3.5 * sin(t * 1.7 - 0.6) * idle, 0, 0)
	add(heads, -2.6 * sin(t * 1.7 - 0.9) * idle, 0, 0)
	add(jaws, 2.5 * sin(t * 1.7 - 0.4) * idle, 0, 0)
	-- looking around, with pauses
	local look = math.clamp(math.noise(t * 0.22, seed) * 3.2, -1, 1)
	addNeck(0, 18 * look * calm, 0)
	add(heads, 5 * math.noise(t * 0.3, seed + 9) * calm, 13 * look * calm, 6 * look * calm)
	-- shift of weight
	move(hips, Vector3.new(H * 0.008 * sin(t * 0.55) * calm, 0, 0))

	-- tail, tentacles: a wave that travels to the tip
	for _, n in sways do
		local w = t * (1.2 + 2.2 * go) - n.index * 0.75
		local k = (6 + 3 * n.index) * (1 - 0.5 * busy) * idle
		n.rot += Vector3.new(rad(2.2 * sin(w * 0.8) + 5 * wCharge - 3 * wFire), rad(k * sin(w + n.side)), 0)
	end

	-- wings: soft idle flutter, a few strong beats every eight seconds, full beats when flying
	local gust = math.clamp(sin((t % 8) / 2.6 * pi), 0, 1) * (if (t % 8) < 2.6 then 1 else 0) * calm
	local beat = 0.55 + 0.75 * gust + 0.75 * wFly
	local before = flap
	flap = (flap + dt * beat * math.clamp(math.sqrt(22 / RIG.height), 0.8, 3)) % 1
	local force = math.max(wFly, gust * 0.4)
	if before < 0.25 and flap >= 0.25 and force > 0.2 and #wings > 0 then -- the wings start to push down: for VoxelSFX
		model:SetAttribute("FlapLoud", force)
		model:SetAttribute("FlapCue", now)
	end
	local amp = (6 * idle + 20 * gust) * (1 - 0.5 * go) + 32 * wFly + 5 * wFire
	local f = flap * 2 * pi
	local open = 18 * wCharge + 12 * wFire + 26 * roar + 24 * rear + 8 * gust + 4 * wFly
	local back = 16 * wRun + 8 * wWalk + 12 * wFire * (0.6 + kick) - 8 * wCharge - 8 * roar
	addWings(1, open + amp * sin(f), back + amp * 0.2 * cos(f))
	-- the outer wing only folds down and back from its rest pose, on the way up, like a real one: the panels of the
	-- membrane then slide over each other, and turning them the other way would open gaps between them
	addWings(2, -amp * 0.32 * (1 + cos(f - 0.4)), math.max(0, back) * 0.5)
	addWings(3, -amp * 0.28 * (1 + cos(f - 1)), math.max(0, back) * 0.35 + amp * 0.1 * (1 + cos(f - 0.8)))

	-- walking and running
	local reach = 0
	for _, leg in legs do
		reach += (leg.a + leg.b) / #legs
	end
	local stride = math.max(0.01, math.min(H * (0.17 + 0.15 * runPart), reach * (0.5 + 0.35 * runPart)))
	local duty = 0.62 - 0.2 * runPart
	local pace = math.max(speedNow, H * (0.26 + 0.6 * runPart)) -- on the spot it still steps
	if speedNow > H * 0.03 then
		pace = speedNow
	end
	gait = (gait + dt * pace * duty / stride) % 1
	local g = gait * 2 * pi
	move(hips, Vector3.new(0, (-0.012 * go + 0.008 * cos(g * 2) * wWalk + 0.03 * sin(g + 0.6) * wRun) * H, 0))
	add(hips, (1 * wWalk + 5.5 * wRun) * sin(g), 2.5 * sin(g) * wWalk, 2.2 * cos(g) * wWalk)
	addNeck((-4 * wWalk - 16 * wRun) - 6 * sin(g - 0.5) * wRun + 3 * sin(g * 2) * wWalk, 0, 0)
	add(heads, (3 * wWalk + 13 * wRun) + 3 * sin(g - 0.9) * wRun, 0, 0)
	for _, arm in arms do
		local s = sin(g + (if arm.side > 0 then 0 else pi))
		add({ arm.upper }, (16 * wWalk + 34 * wRun) * s + 4 * breathe * idle - 30 * wCharge + 12 * wFire + 40 * rear, 0, 5 * breathe * arm.side * idle)
		add({ arm.lower }, 12 * go + 25 * wCharge + 18 * wRun + 20 * rear, 0, 0)
	end

	-- flying: the body rides against the wing beats, legs hang
	local lift = (model:GetAttribute("FlyLift") or 0.3) * H
	move(hips, Vector3.new(0, wFly * (lift - H * 0.03 * sin(f - 0.5)), 0))
	add(hips, 6 * wFly, 0, 0)
	addNeck(-12 * wFly, 0, 0)

	-- the breath: rear back and hold it in, then strike forward low and sweep, shaking with the force
	local shake = math.noise(t * 19, 3) * 2
	addNeck(44 * wCharge, 0, 0)
	add(heads, -36 * wCharge + shake * wCharge * 0.8, shake * wCharge, 0)
	add(jaws, 9 * wCharge - (20 + 2 * shake) * wFire, 0, 0)
	add(chests, 6 * wCharge - 4 * wFire - 5 * kick, 0, 0)
	move(hips, Vector3.new(0, -0.018 * H * wCharge - 0.01 * H * wFire, H * (0.03 * wCharge + 0.02 * kick)))
	local sweep = sin(ts * 1.35)
	addNeck((-30 - 14 * kick + 5 * sin(ts * 2.3)) * wFire, (30 * sweep + shake) * wFire, 0)
	add(heads, (14 + 8 * kick + shake) * wFire, 12 * sin(ts * 1.35 + 0.5) * wFire, -8 * sweep * wFire)

	-- roar, slam, bite
	addNeck(26 * roar + 10 * rear - 20 * crouch + 16 * pull - 30 * snap, 7 * sin(tr * 15) * roar, 0)
	add(heads, 6 * roar - 8 * rear + 12 * crouch - 12 * pull + 20 * snap, 9 * sin(tr * 15 - 0.5) * roar, 0)
	add(jaws, -(24 + shake * 2) * roar - 18 * rear - 22 * pull + 14 * snap, 0, 0)
	add(chests, 5 * roar - 4 * crouch, 0, 0)
	add(hips, 20 * rear - 3 * crouch, 0, 0)
	move(hips, Vector3.new(0, H * (0.015 * rear - 0.05 * crouch), H * (0.02 * pull - 0.05 * snap)))

	-- lids and doors
	wOpen = approach(wOpen, if model:GetAttribute("Open") then 1 else 0, 7, dt)
	for _, n in closers do
		local c = RIG.closed[n.name]
		local rattle = if t % 5 < 0.5 and wOpen < 0.05 then math.abs(sin(t * 28)) * 5 * idle else 0
		local k = 1 - wOpen - rattle / math.max(1, math.abs(c[1]) + math.abs(c[2]) + math.abs(c[3]))
		n.rot += Vector3.new(rad(c[1]), rad(c[2]), rad(c[3])) * k
	end

	-- weapons, pickups: floats and turns on the spot
	if on.float then
		for _, n in order do
			if not n.up then
				n.pos += Vector3.new(0, H * (0.08 + 0.05 * sin(t * 1.8)), 0)
				n.rot += Vector3.new(0, t * 0.9, 0)
			end
		end
	end

	-- pose the bones, parents first
	for _, n in order do
		if n.ik then
			continue
		end
		local r = n.rest.Rotation
		local x = r:Inverse() * CFrame.new(n.pos) * CFrame.fromEulerAnglesYXZ(n.rot.X, n.rot.Y, n.rot.Z) * r
		n.bone.Transform = x
		n.posed = (if n.up then n.up.posed * n.rel else n.rel) * x
	end
	-- and the legs last, reaching for their footprints
	for _, leg in legs do
		local phase = (gait + leg.phase + (leg.gallop - leg.phase) * runPart) % 1
		local z, y
		local down = phase < duty
		if down and not leg.down and go > 0.5 and wFly < 0.3 then -- a foot lands: VoxelSFX listens to this
			model:SetAttribute("StepRun", runPart)
			model:SetAttribute("StepCue", now)
		end
		leg.down = down
		if down then
			z, y = stride * (phase / duty - 0.5), 0
		else
			local q = (phase - duty) / (1 - duty)
			z, y = stride * (0.5 - ease(q)), sin(q * pi) * H * (0.045 + 0.04 * runPart)
		end
		local target = leg.foot + Vector3.new(0, y, z) * go
		if leg.pair == 0 and #legs > 2 then
			target += Vector3.new(0, H * 0.2 * rear, -H * 0.05 * rear)
		end
		if wFly > 0.01 then
			local up = leg.upper.up
			local hang = up.posed * (up.rest:Inverse() * (leg.foot + Vector3.new(0, H * 0.035, H * (0.06 + 0.012 * sin(f - 1)))))
			target = target:Lerp(hang, wFly)
		end
		solveLeg(leg, target)
	end
end

-- bones are the expensive part of a detailed model: full speed only close by, less far away or out of sight
local function rate(camera: Camera): number
	local p = camera.CFrame:PointToObjectSpace(root.Position)
	local room = H * 1.6
	if p.Z > room or math.max(math.abs(p.X) / 1.8, math.abs(p.Y)) - room > math.abs(p.Z) then
		return 12
	end
	local far = p.Magnitude
	local detail = model:GetAttribute("Detail") or 1 -- VoxelVFX lowers it on a computer that cannot keep up
	return math.min(if far > H * 10 then 20 elseif far > H * 5 then 30 else 60, if detail < 0.5 then 24 elseif detail < 1 then 36 else 60)
end

local rested, waited = true, 0
local link
link = RunService.PreSimulation:Connect(function(dt: number)
	if not model:IsDescendantOf(Workspace) or not root.Parent then
		return
	end
	if model:GetAttribute("Animate") == false or model:GetAttribute("Dissolve") then
		if not rested then
			rested = true
			for _, n in order do
				n.bone.Transform = CFrame.identity
			end
		end
		return
	end
	local camera = Workspace.CurrentCamera
	if camera and (camera.CFrame.Position - root.Position).Magnitude > FAR then
		lastPos = root.Position
		return
	end
	if model:GetScale() ~= builtScale then
		measure()
	end
	rested = false
	waited += dt
	if camera and waited < 1 / rate(camera) - 0.003 then
		return
	end
	step(math.min(waited, 0.1))
	waited = 0
end)
script.Destroying:Connect(function()
	link:Disconnect()
end)

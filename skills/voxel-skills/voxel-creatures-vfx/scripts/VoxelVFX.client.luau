-- Effects for one voxel model. Runs on each player's computer, so it costs the server nothing.
-- Control it from any server script with attributes on the model (visual only: do the damage on the server):
--   Breath   true / false      0.95 s of charging, then the breath, with the ground breaking where it lands
--   Roar, Slam                 one-shots: set them to workspace:GetServerTimeNow(), any new value plays them again
--   Power    true / false      keeps the full aura on (rage, boss phase, rare weapon)
--   Open     true / false      a chest or door that is open also shows the full aura
--   Dissolve true              bursts and vanishes (death)
--   VFX      false             turns everything off
--   AutoDetail false           keeps the full detail even when the computer cannot keep up
-- It watches the frame rate and lowers the attribute Detail (1, 0.6, 0.3) on this computer only.
-- What made it stutter before, so that it is not done again: changing Size, Rate or EmissiveStrength on every frame, and
-- one emitter of each kind per bone.
local ContentProvider = game:GetService("ContentProvider")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

--@CONFIG@
local FAR = math.min(350, FX.height * 12) -- studs from the camera at which the effects stop
local CHARGE = 0.95 -- VoxelAnim uses the same number

local model = script.Parent
-- the model may still be arriving from the server when this starts: wait until it stops growing
local count = -1
while count ~= #model:GetDescendants() or not model:FindFirstChildWhichIsA("Bone", true) do
	count = #model:GetDescendants()
	task.wait(0.3)
end
local studs = model:GetAttribute("StudTexture") or ""
local rng = Random.new()
local cubes, soft = FX.style ~= "soft", FX.style ~= "cubes"
local share = if FX.style == "mix" then 0.6 else 1 -- each family gives way to the other when both are on

local colors = {}
for i, c in FX.colors do
	colors[i] = Color3.fromRGB(c[1], c[2], c[3])
end
local fade = ColorSequence.new({
	ColorSequenceKeypoint.new(0, colors[1]),
	ColorSequenceKeypoint.new(0.35, colors[2]),
	ColorSequenceKeypoint.new(1, colors[3]),
})

-- our own textures when they were uploaded, Roblox's built-in ones when not
local STOCK = {
	glow = "rbxasset://textures/particles/explosion01_implosion_main.dds",
	smoke = "rbxasset://textures/particles/smoke_main.dds",
	star = "rbxasset://textures/particles/sparkles_main.dds",
	ring = "rbxasset://textures/particles/explosion01_shockwave_main.dds",
}
local FALLBACK = { shard = "star", flame = "glow", bolt = "star", drop = "glow", leaf = "star", wisp = "smoke", ring = "ring" }

local function curve(...: number): NumberSequence -- time, value, time, value...
	local a, keys = { ... }, {}
	for i = 1, #a, 2 do
		table.insert(keys, NumberSequenceKeypoint.new(a[i], a[i + 1]))
	end
	return NumberSequence.new(keys)
end

task.spawn(function() -- the first breath must not be what downloads its pictures
	local list = { studs }
	for _, t in FX.tex do
		table.insert(list, t)
	end
	for _, t in STOCK do
		table.insert(list, t)
	end
	pcall(function()
		ContentProvider:PreloadAsync(list)
	end)
end)

local function emitter(parent: Instance, kind: string, props: { [string]: any }): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	local own = FX.tex[kind]
	if kind == "stud" then
		e.Texture = studs
		e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4 -- one stud of the sheet per particle
		e.FlipbookMode = Enum.ParticleFlipbookMode.Random
		e.LightEmission = 0.1 -- more than this and a crowd of them burns to plain white
		e.Brightness = 1.1
		e.RotSpeed = NumberRange.new(-120, 120)
	elseif own and own ~= "" then
		e.Texture = own
		e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2
		e.FlipbookMode = Enum.ParticleFlipbookMode.Random
		e.LightEmission = 0.45
		e.Brightness = 1.6
	else
		e.Texture = STOCK[kind] or STOCK[FALLBACK[kind] or "glow"]
		e.LightEmission = if kind == "smoke" then 0.15 else 0.45
		e.Brightness = 1.3
	end
	e.LightInfluence = 0
	e.Color = fade
	e.Rotation = NumberRange.new(0, 360)
	for k, v in props do
		(e :: any)[k] = v
	end
	e.Parent = parent
	return e
end

-- ---------- the skeleton ----------
local bones, points = {}, {}
local function collect()
	table.clear(bones)
	table.clear(points)
	local seen = {}
	for _, d in model:GetDescendants() do
		if d:IsA("Bone") and not seen[d.Name] then
			seen[d.Name] = true
			if string.sub(d.Name, 1, 3) == "FX_" then
				points[string.sub(d.Name, 4)] = d
			elseif d.Name ~= "Root" then
				table.insert(bones, d)
			end
		end
	end
end
collect()

local s = model:GetScale()
local H, W, CUBE = FX.height * s, math.max(FX.width, FX.height * 0.6) * s, FX.cube * s
local body = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
local box, boxSize = model:GetBoundingBox()
local boxOffset = body.CFrame:ToObjectSpace(box)

-- inside the model, so that destroying it takes its effects along
local holder = Instance.new("Folder")
holder.Name = "VFX"
holder.Parent = model
local AWAY = CFrame.new(0, -1e4, 0)

local function ghost(size: Vector3, color: Color3?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Size = size
	p.Transparency = if color then 0 else 1
	if color then
		p.Color = color
		p.Material = Enum.Material.Neon
	end
	p.Parent = holder
	return p
end

local function studded(p: Part, k: number, tint: Color3)
	for _, face in Enum.NormalId:GetEnumItems() do
		local t = Instance.new("Texture")
		t.Texture = studs
		t.Face = face
		t.StudsPerTileU = k * 4
		t.StudsPerTileV = k * 4
		t.Color3 = tint
		t.Parent = p
	end
end

-- ---------- always on ----------
local steady = {} -- { emitter, normal rate, extra rate at full power }
local function always(e: ParticleEmitter, rate: number, extra: number)
	e.Rate = rate
	table.insert(steady, { e = e, rate = rate, extra = extra })
end

-- a creature gives off particles from every bone; an object has too few, so it uses its whole volume
local wrap, wrapOffset
local hosts = bones
if #bones < 4 and bones[1] then
	wrap = ghost(boxSize * 0.8)
	wrapOffset = bones[1].WorldCFrame:ToObjectSpace(box)
	hosts = { wrap }
end
-- eight bones far from each other cover the body as well as all of them, with a quarter of the emitters
if #hosts > 8 then
	local chosen = { hosts[1] }
	while #chosen < 8 do
		local best, gap = nil, -1
		for _, b in hosts do
			local d = math.huge
			for _, c in chosen do
				d = math.min(d, (b.WorldPosition - c.WorldPosition).Magnitude)
			end
			if d > gap then
				best, gap = b, d
			end
		end
		table.insert(chosen, best)
	end
	hosts = chosen
end
for _, b in hosts do
	local n = #hosts
	if cubes then
		-- particles are born inside the body, so they need a push to get out
		local e = emitter(b, "stud", {
			Size = NumberSequence.new(CUBE * FX.size, CUBE * FX.size * 0.2),
			Lifetime = NumberRange.new(FX.life * 0.6, FX.life),
			Speed = NumberRange.new(FX.speed * s + H * 0.08, FX.speed * s + H * 0.2),
			SpreadAngle = Vector2.new(180, 180),
			Drag = FX.drag,
			Acceleration = Vector3.new(0, FX.rise * s, 0),
		})
		always(e, FX.rate * share / n, FX.rate * 1.2 * share / n)
	end
	if soft then
		local push = NumberRange.new(FX.speed * s + H * 0.08, FX.speed * s + H * 0.18)
		always(emitter(b, "smoke", {
			Size = curve(0, H * 0.05, 1, H * 0.2),
			Transparency = curve(0, 1, 0.25, 0.86, 1, 1),
			Lifetime = NumberRange.new(FX.life * 0.7, FX.life * 1.2),
			Speed = push,
			SpreadAngle = Vector2.new(180, 180),
			Drag = FX.drag,
			RotSpeed = NumberRange.new(-40, 40),
			Acceleration = Vector3.new(0, FX.rise * 0.6 * s, 0),
		}), 34 * share / n, 60 * share / n)
		always(emitter(b, FX.motif, {
			Size = curve(0, 0, 0.15, H * 0.055, 1, 0),
			Transparency = curve(0, 0.1, 0.7, 0.2, 1, 1),
			Lifetime = NumberRange.new(FX.life * 0.6, FX.life),
			Speed = push,
			SpreadAngle = Vector2.new(180, 180),
			Drag = FX.drag,
			RotSpeed = NumberRange.new(-90, 90),
			Acceleration = Vector3.new(0, FX.rise * s, 0),
		}), 46 * share / n, 110 * share / n)
		always(emitter(b, "star", {
			Size = curve(0, 0, 0.3, H * 0.035, 1, 0),
			Lifetime = NumberRange.new(0.5, 1),
			Speed = push,
			SpreadAngle = Vector2.new(180, 180),
			Drag = 2,
		}), 24 * share / n, 60 * share / n)
	end
end

local radius = 0.56 * W
local ring = ghost(Vector3.new(radius * 1.6, 0.2, radius * 1.6))
local circle = {
	Shape = Enum.ParticleEmitterShape.Cylinder,
	ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
	EmissionDirection = Enum.NormalId.Top,
	Lifetime = NumberRange.new(1.2, 2),
	Speed = NumberRange.new(H * 0.08, H * 0.2),
}
if cubes then
	local e = emitter(ring, "stud", circle)
	e.Size = NumberSequence.new(CUBE * 1.4, CUBE * 0.2)
	always(e, FX.ring * share, FX.ring * 2)
end
if soft then
	local e = emitter(ring, "smoke", circle)
	e.Size = curve(0, H * 0.1, 1, H * 0.3)
	e.Transparency = curve(0, 1, 0.3, 0.88, 1, 1)
	e.Speed = NumberRange.new(0, H * 0.03)
	always(e, 14 * share, 26)
	-- strands of energy climbing around the model, only with power
	local w = emitter(ring, "wisp", circle)
	w.Size = curve(0, H * 0.12, 1, H * 0.34)
	w.Transparency = curve(0, 1, 0.2, 0.35, 1, 1)
	w.Speed = NumberRange.new(H * 0.35, H * 0.6)
	w.Lifetime = NumberRange.new(0.5, 0.9)
	w.Rotation = NumberRange.new(-8, 8)
	always(w, 0, 34)
end

-- blades that slice around the body: flat on the ground plane, spinning with their centre on the model
local waist = ghost(Vector3.one * 0.2)
if soft and (FX.tex.blade or "") ~= "" then
	for i = 1, 2 do
		always(emitter(waist, "blade", {
			Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
			EmissionDirection = Enum.NormalId.Top,
			LockedToPart = true,
			Speed = NumberRange.new(0.05, H * 0.09),
			SpreadAngle = Vector2.new(9, 9),
			Size = curve(0, W * 0.45, 0.3, W * (0.62 + 0.14 * i), 1, W * (0.7 + 0.16 * i)),
			Transparency = curve(0, 1, 0.15, 0.1, 0.6, 0.4, 1, 1),
			Lifetime = NumberRange.new(0.45, 0.8),
			RotSpeed = if i == 1 then NumberRange.new(420, 640) else NumberRange.new(-640, -420),
		}), 0, 7)
	end
end

-- orbit: studded cubes, or balls of light with a tail
local shards, shardCF = {}, {}
local count = if cubes then FX.shards else math.max(3, math.ceil(FX.shards / 3))
for i = 1, count do
	local p
	if cubes then
		local k = (if i % 3 == 1 then 1 else 0.6) * H * 0.045
		p = ghost(Vector3.one * k, colors[2])
		studded(p, k, colors[1])
	else
		p = ghost(Vector3.one * 0.2)
		always(emitter(p, "glow", {
			LockedToPart = true,
			Speed = NumberRange.new(0),
			Lifetime = NumberRange.new(0.5),
			Size = curve(0, H * 0.07, 1, H * 0.04),
			Transparency = curve(0, 1, 0.3, 0.2, 1, 1),
		}), 8, 4)
	end
	if soft and (not cubes or i % 3 == 1) then
		local a, b = Instance.new("Attachment"), Instance.new("Attachment")
		a.Position, b.Position = Vector3.new(0, H * 0.014, 0), Vector3.new(0, -H * 0.014, 0)
		a.Parent, b.Parent = p, p
		local t = Instance.new("Trail")
		t.Attachment0, t.Attachment1 = a, b
		t.Lifetime = 0.9
		t.Color = fade
		t.Transparency = NumberSequence.new(0.25, 1)
		t.WidthScale = NumberSequence.new(1, 0)
		t.LightEmission = 0.5
		t.LightInfluence = 0
		t.FaceCamera = true
		t.Parent = p
	end
	shards[i], shardCF[i] = p, CFrame.identity
end

-- ---------- the mouth: charge, strike, breath ----------
local mouth = ghost(Vector3.one * 0.4)
local gatherBall = ghost(Vector3.one * H * 0.42)
local charging = {}
local function charge(e: ParticleEmitter, rate: number)
	e.Enabled = false
	e.Rate = rate
	table.insert(charging, e)
end
local inward = {
	Shape = Enum.ParticleEmitterShape.Sphere,
	ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
	ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward,
	LockedToPart = true,
	Lifetime = NumberRange.new(0.4),
	Speed = NumberRange.new(H * 0.5),
}
if cubes then
	local e = emitter(gatherBall, "stud", inward)
	e.Size = NumberSequence.new(CUBE * 2, CUBE * 0.5)
	charge(e, 90 * share)
end
if soft then
	local e = emitter(gatherBall, "glow", inward)
	e.Size = curve(0, 0, 0.5, H * 0.035, 1, H * 0.01)
	e.Squash = NumberSequence.new(1.6)
	charge(e, 80 * share)
	local m = emitter(gatherBall, FX.motif, inward)
	m.Size = curve(0, 0, 0.5, H * 0.07, 1, H * 0.02)
	charge(m, 40 * share)
	charge(emitter(mouth, "wisp", {
		LockedToPart = true,
		Speed = NumberRange.new(0),
		Lifetime = NumberRange.new(0.18, 0.3),
		Size = curve(0, H * 0.1, 1, H * 0.3),
		Transparency = curve(0, 0.2, 1, 1),
		RotSpeed = NumberRange.new(-300, 300),
	}), 26 * share)
end
charge(emitter(mouth, "glow", {
	LockedToPart = true,
	Speed = NumberRange.new(0),
	Lifetime = NumberRange.new(0.2),
	Size = curve(0, H * 0.16, 1, H * 0.22),
	Transparency = curve(0, 0.4, 1, 1),
}), 14)
local orb = ghost(Vector3.one, colors[1])
orb.Shape = Enum.PartType.Ball

local jets = {} -- { emitter, how much longer than the average it flies }
local speed = FX.breath.speed * FX.height / 25 * s
local function jet(kind: string, rate: number, from: number, to: number, props: { [string]: any }?)
	local e = emitter(mouth, kind, {
		EmissionDirection = Enum.NormalId.Front,
		Enabled = false,
		Rate = rate,
		Speed = NumberRange.new(speed * 0.9, speed * 1.1),
		SpreadAngle = Vector2.new(FX.breath.spread, FX.breath.spread),
		Acceleration = Vector3.new(0, FX.breath.drop * s, 0),
		Size = curve(0, from, 1, to),
		VelocityInheritance = 0.2,
	})
	for k, v in props or {} do
		(e :: any)[k] = v
	end
	table.insert(jets, e)
	return e
end
if cubes then
	jet("stud", 150 * share, CUBE * 1.2, CUBE * 4.4)
end
if soft then
	local half = Vector2.new(FX.breath.spread * 0.5, FX.breath.spread * 0.5)
	jet("smoke", 46 * share, H * 0.05, H * 0.4, { Transparency = curve(0, 0.6, 0.5, 0.72, 1, 1), RotSpeed = NumberRange.new(-90, 90) })
	jet("glow", 80, H * 0.05, H * 0.2, { Transparency = curve(0, 0.15, 0.4, 0.55, 1, 1), SpreadAngle = half })
	jet(FX.motif, 80 * share, H * 0.04, H * 0.15, {
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Rotation = NumberRange.new(0),
		Transparency = curve(0, 0.1, 0.8, 0.2, 1, 1),
	})
	if (FX.tex.blade or "") ~= "" then
		-- blades corkscrew around the jet
		for i = -1, 1, 2 do
			jet("blade", 13, H * 0.08, H * 0.62, {
				Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
				SpreadAngle = Vector2.zero,
				RotSpeed = NumberRange.new(i * 800),
				Transparency = curve(0, 0.2, 0.7, 0.3, 1, 1),
				Acceleration = Vector3.zero,
			})
		end
	end
end
local blast = emitter(mouth, "ring", {
	Enabled = false,
	Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
	EmissionDirection = Enum.NormalId.Front,
	Speed = NumberRange.new(H * 0.3, H * 1.1),
	Lifetime = NumberRange.new(0.3, 0.45),
	Size = curve(0, H * 0.08, 1, H * 0.9),
	Transparency = curve(0, 0, 0.5, 0.35, 1, 1),
	RotSpeed = NumberRange.new(-160, 160),
})
local puff = emitter(mouth, "smoke", {
	Enabled = false,
	EmissionDirection = Enum.NormalId.Front,
	Speed = NumberRange.new(H * 0.08, H * 0.2),
	SpreadAngle = Vector2.new(25, 25),
	Lifetime = NumberRange.new(0.8, 1.5),
	Size = curve(0, H * 0.04, 1, H * 0.2),
	Transparency = curve(0, 0.6, 1, 1),
	Acceleration = Vector3.new(0, H * 0.12, 0),
})

-- ---------- the ground: where the breath lands, and the rupture ----------
local hitSpot = ghost(Vector3.new(H * 0.12, 0.2, H * 0.12))
local splash = {}
local function splashes(kind: string, rate: number, props: { [string]: any })
	local e = emitter(hitSpot, kind, props)
	e.Enabled = false
	e.Rate = rate
	table.insert(splash, e)
end
local up = Enum.NormalId.Top
if cubes then
	splashes("stud", 70 * share, {
		EmissionDirection = up, Speed = NumberRange.new(H * 0.5, H * 1.1), SpreadAngle = Vector2.new(60, 60),
		Acceleration = Vector3.new(0, -H * 2.4, 0), Lifetime = NumberRange.new(0.5, 0.9),
		Size = NumberSequence.new(CUBE * 2.4, CUBE * 0.6),
	})
end
if soft then
	splashes(FX.motif, 60 * share, {
		EmissionDirection = up, Speed = NumberRange.new(H * 0.5, H * 1.2), SpreadAngle = Vector2.new(65, 65),
		Acceleration = Vector3.new(0, -H * 1.6, 0), Lifetime = NumberRange.new(0.4, 0.8), Rotation = NumberRange.new(0),
		Orientation = Enum.ParticleOrientation.VelocityParallel, Size = curve(0, H * 0.12, 1, 0),
	})
	splashes("smoke", 34, {
		EmissionDirection = up, Speed = NumberRange.new(H * 0.1, H * 0.4), SpreadAngle = Vector2.new(80, 80), Drag = 2,
		Lifetime = NumberRange.new(0.7, 1.2), Size = curve(0, H * 0.1, 1, H * 0.42), Transparency = curve(0, 0.65, 1, 1),
	})
end
splashes("ring", 5, {
	EmissionDirection = up, Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Speed = NumberRange.new(0.05),
	Lifetime = NumberRange.new(0.35), Size = curve(0, H * 0.1, 1, H * 0.75), Transparency = curve(0, 0.2, 1, 1), ZOffset = 1,
})

local shock = ghost(Vector3.one * 0.2)
local shockRing = emitter(shock, "ring", {
	Enabled = false, EmissionDirection = up, Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
	Speed = NumberRange.new(0.05, 0.5), Lifetime = NumberRange.new(0.5, 0.75), Size = curve(0, H * 0.2, 0.5, H * 1.9, 1, H * 2.4),
	Transparency = curve(0, 0, 0.4, 0.2, 1, 1), RotSpeed = NumberRange.new(-60, 60), ZOffset = 1,
})
local shockDust = emitter(shock, "smoke", {
	Enabled = false, EmissionDirection = up, Speed = NumberRange.new(H * 0.4, H * 1.1), SpreadAngle = Vector2.new(88, 88), Drag = 3,
	Lifetime = NumberRange.new(0.8, 1.5), Size = curve(0, H * 0.12, 1, H * 0.5), Transparency = curve(0, 0.6, 1, 1),
})
local shockBlade = soft and (FX.tex.blade or "") ~= "" and emitter(shock, "blade", {
	Enabled = false, EmissionDirection = up, Orientation = Enum.ParticleOrientation.VelocityPerpendicular, SpreadAngle = Vector2.new(14, 14),
	Speed = NumberRange.new(0.05, H * 0.25), Lifetime = NumberRange.new(0.35, 0.6), Size = curve(0, H * 0.3, 1, H * 2.1),
	Transparency = curve(0, 0.05, 0.5, 0.25, 1, 1), RotSpeed = NumberRange.new(500, 900), ZOffset = 1,
}) or nil

-- everything made of parts comes from fixed pools: nothing is created while fighting
local moving, movingCF = {}, {} -- parts handed to BulkMoveTo this frame
local function place(p: Part, cf: CFrame)
	table.insert(moving, p)
	table.insert(movingCF, cf)
end

local CRACKS, JOINTS, nextSet = 7, 3, 0
local cracks = {}
for i = 1, CRACKS * JOINTS * 2 do -- two ruptures can be open at once
	local p = ghost(Vector3.one * 0.1, colors[2])
	p.CFrame = AWAY
	cracks[i] = { p = p, born = -100, at = AWAY, len = 1, wide = 1, delay = 0 }
end
local chunks, nextChunk = {}, 0
if cubes then
	for i = 1, 18 do
		local k = H * (0.035 + 0.045 * rng:NextNumber())
		local p = ghost(Vector3.one * k, colors[2])
		p.Material = Enum.Material.SmoothPlastic
		studded(p, k, colors[if i % 3 == 0 then 3 else 2])
		p.CFrame = AWAY
		chunks[i] = { p = p, size = k, born = -100, life = 1, from = Vector3.zero, vel = Vector3.zero, spin = Vector3.zero, spike = false }
	end
end

local detail = 1
local function rupture(at: Vector3, reach: number)
	local now = os.clock()
	shock.CFrame = CFrame.new(at + Vector3.new(0, 0.3, 0))
	shockRing:Emit(3)
	shockDust:Emit(math.ceil(22 * detail))
	if shockBlade then
		shockBlade:Emit(6)
	end
	local turn = rng:NextNumber() * math.pi
	nextSet = 1 - nextSet
	for c = 0, math.ceil(CRACKS * detail) - 1 do
		local a = turn + (c + rng:NextNumber(-0.25, 0.25)) / CRACKS * 2 * math.pi
		local p = at + Vector3.new(0, 0.12, 0)
		local long = reach * rng:NextNumber(0.6, 1)
		for j = 1, JOINTS do
			local b = a + rng:NextNumber(-0.55, 0.55)
			local dir = Vector3.new(math.cos(b), 0, math.sin(b))
			local len = long / JOINTS * rng:NextNumber(0.8, 1.2)
			local k = cracks[(nextSet * CRACKS + c) * JOINTS + j]
			k.at = CFrame.lookAt(p + dir * len / 2, p + dir * len)
			k.len, k.wide = len * 1.06, H * 0.035 * (1.15 - j / JOINTS)
			k.born, k.delay = now, (j - 1) * 0.045
			p += dir * len
		end
	end
	for _ = 1, if #chunks > 0 then math.ceil(10 * detail) else 0 do
		nextChunk = nextChunk % #chunks + 1
		local k, a = chunks[nextChunk], rng:NextNumber() * 2 * math.pi
		k.spike, k.born, k.life = false, now, rng:NextNumber(0.8, 1.3)
		k.from = at + Vector3.new(math.cos(a), 0, math.sin(a)) * reach * rng:NextNumber(0.05, 0.4)
		k.vel = Vector3.new(math.cos(a) * rng:NextNumber(0.2, 0.7), rng:NextNumber(0.8, 1.6), math.sin(a) * rng:NextNumber(0.2, 0.7)) * H
		k.spin = rng:NextUnitVector() * rng:NextNumber(3, 9)
	end
end

-- a studded block that bursts out of the floor along the sweep of the breath
local function spike(at: Vector3)
	if #chunks == 0 then
		return
	end
	nextChunk = nextChunk % #chunks + 1
	local k = chunks[nextChunk]
	k.spike, k.born, k.life = true, os.clock(), 1.3
	k.from = at + Vector3.new(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1)) * H * 0.07
	k.spin = Vector3.new(rng:NextNumber(-0.5, 0.5), rng:NextNumber() * 3, rng:NextNumber(-0.5, 0.5))
end

local function animateParts(now: number)
	for _, k in cracks do
		local t = now - k.born - k.delay
		if t > 0 and t < 2 then
			local w = math.min(1, t / 0.06) * (1 - math.max(0, (t - 0.7) / 1.3)) -- tears open, then closes
			local look = math.ceil(w * 5)
			if not k.shown or k.look ~= look then -- in five steps: a new size costs far more than a new place
				k.shown, k.look = true, look
				k.p.Size = Vector3.new(math.max(0.05, k.wide * look / 5), 0.12, k.len)
				k.p.Color = colors[2]:Lerp(colors[3], math.min(1, t / 1.5))
				place(k.p, k.at)
			end
		elseif k.shown then
			k.shown = false
			place(k.p, AWAY)
		end
	end
	for _, k in chunks do
		local t = now - k.born
		if t >= 0 and t < k.life then
			local left = math.ceil(math.min(1, (k.life - t) / 0.35) * 4) / 4
			local size = if k.spike then Vector3.new(k.size, k.size * 3.4, k.size) * left else Vector3.one * k.size * left
			if not k.shown or k.look ~= size then
				k.shown, k.look = true, size
				k.p.Size = size
			end
			if k.spike then
				local rise = math.min(1, t / 0.09)
				place(k.p, CFrame.new(k.from + Vector3.new(0, k.size * (rise * 2.6 - 1.4) * left, 0)) * CFrame.Angles(k.spin.X, k.spin.Y, k.spin.Z))
			else
				local y = k.vel.Y * t - H * 1.9 * t * t
				place(k.p, CFrame.new(k.from + Vector3.new(k.vel.X * t, math.max(k.size / 2, y), k.vel.Z * t)) * CFrame.Angles(k.spin.X * t, k.spin.Y * t, k.spin.Z * t))
			end
		elseif k.shown then
			k.shown = false
			place(k.p, AWAY)
		end
	end
end

-- ---------- light and glow of the body ----------
local light = Instance.new("PointLight")
light.Color = colors[2]
light.Range = math.min(60, H * 1.4)
light.Shadows = false
light.Parent = points.Core or bones[1] or body
local glowing = {}
for _, d in model:GetDescendants() do
	if d:IsA("SurfaceAppearance") and d.EmissiveStrength > 1.5 then
		table.insert(glowing, { skin = d, base = d.EmissiveStrength })
	end
end

local on, dissolved = true, false
local function setEnabled(v: boolean)
	on = v
	for _, k in steady do
		k.e.Enabled = v
	end
	light.Enabled = v
	for _, p in shards do
		if cubes then
			p.Transparency = if v then 0 else 1
		end
		for _, t in p:GetChildren() do
			if t:IsA("Texture") then
				t.Transparency = if v then 0 else 1
			elseif t:IsA("Trail") then
				t.Enabled = v
			end
		end
	end
	if not v then
		for _, list in { charging, jets, splash } do
			for _, e in list do
				e.Enabled = false
			end
		end
		orb.CFrame = AWAY
	end
end

local function dissolve()
	dissolved = true
	for _, k in steady do
		if k.rate > 0 then
			k.e.Drag = 1
			k.e:Emit(math.ceil(k.rate * 2))
		end
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and not d:IsDescendantOf(holder) then
			d.LocalTransparencyModifier = 1
		end
	end
	setEnabled(false)
end

-- ---------- camera shake, only for players close to it ----------
local trauma = 0
local function shakeCamera(amount: number)
	local camera = Workspace.CurrentCamera
	if camera and FX.shake > 0 then
		local d = (camera.CFrame.Position - body.Position).Magnitude
		trauma = math.max(trauma, amount * FX.shake * math.clamp(1 - (d - H) / (H * 5), 0, 1))
	end
end

-- ---------- every frame ----------
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.FilterDescendantsInstances = { model }

-- ---------- detail: as much as this computer can draw ----------
local bodyParts = {}
for _, d in model:GetDescendants() do
	if d:IsA("MeshPart") and d.CastShadow then
		table.insert(bodyParts, d)
	end
end
local LEVELS = { 1, 0.6, 0.3 }
local level, frames, since, slow, quick, patience = 1, 0, os.clock(), 0, 0, 6
local function setLevel(n: number)
	level, detail, slow, quick = n, LEVELS[n], 0, 0
	model:SetAttribute("Detail", detail)
	for _, p in bodyParts do
		p.CastShadow = n == 1
	end
end
local function watch(now: number): boolean -- true when the level has changed
	frames += 1
	if now - since < 1 then
		return false
	end
	local fps = frames / (now - since)
	frames, since = 0, now
	if model:GetAttribute("AutoDetail") == false then
		if level ~= 1 then
			setLevel(1)
			return true
		end
		return false
	end
	slow = if fps < 48 then slow + 1 else 0
	quick = if fps > 55 then quick + 1 else math.max(0, quick - 1) -- one bad second does not start the wait again
	if slow >= 2 and level < #LEVELS then
		patience = math.min(60, patience * 2) -- it was not enough: try again later and later, or it would go up and down
		setLevel(level + 1)
		return true
	elseif quick >= patience and level > 1 then
		setLevel(level - 1)
		return true
	end
	return false
end
model:SetAttribute("Detail", 1)

local started = { Roar = -100, Slam = -100 }
for name in started do
	model:GetAttributeChangedSignal(name):Connect(function()
		if model:GetAttribute(name) then
			started[name] = os.clock()
		end
	end)
end
local breathStart, breathing, struck, landed = -100, false, false, false
local power, shownPower, floorY, floorAt, nextSpike = 0, 0, 0, -100, 0
local roarRings, slamDone, lightAt, jetAt = 0, true, 0, 0

local function floorUnder(p: Vector3): number
	local hit = Workspace:Raycast(p, Vector3.new(0, -H * 3, 0), rayParams)
	return if hit then hit.Position.Y else p.Y - boxSize.Y / 2
end

local function enable(list: { ParticleEmitter }, v: boolean)
	for _, e in list do
		e.Enabled = v
	end
end

local link = RunService.PreRender:Connect(function(dt: number)
	if not model:IsDescendantOf(Workspace) then
		return
	end
	table.clear(moving)
	table.clear(movingCF)
	local now = os.clock()
	local pivot = body.CFrame * boxOffset
	local camera = Workspace.CurrentCamera
	local near = camera ~= nil and (camera.CFrame.Position - pivot.Position).Magnitude < FAR
	local want = near and not dissolved and model:GetAttribute("VFX") ~= false
	if want ~= on then
		setEnabled(want)
	end
	if model:GetAttribute("Dissolve") and not dissolved then
		dissolve()
	end
	animateParts(now)

	local changed = watch(now)
	if want then
		if now - floorAt > 0.2 then
			floorAt, floorY = now, floorUnder(pivot.Position)
		end
		local floor = Vector3.new(pivot.Position.X, floorY, pivot.Position.Z)

		-- breath
		local from, aim = points.Mouth, points.Mouth_Aim
		local active = from ~= nil and aim ~= nil and model:GetAttribute("Breath") == true
		if active and not breathing then
			breathStart, struck, landed = now, false, false
		elseif breathing and not active then
			enable(charging, false)
			enable(jets, false)
			enable(splash, false)
			puff:Emit(10)
			orb.CFrame = AWAY
		end
		breathing = active
		local tb = now - breathStart
		if from and aim then
			local a, b = from.TransformedWorldCFrame.Position, aim.TransformedWorldCFrame.Position
			local dir = (b - a).Unit
			mouth.CFrame = CFrame.lookAt(a, b)
			if active then
				gatherBall.CFrame = mouth.CFrame
				local loading = tb < CHARGE
				enable(charging, loading)
				if loading then
					local k = math.clamp(tb / CHARGE, 0, 1) ^ 1.5
					orb.Size = Vector3.one * math.max(0.05, H * 0.07 * k * (1 + 0.15 * math.sin(now * 40)))
					orb.CFrame = CFrame.new(a + dir * H * 0.02)
				else
					if not struck then
						struck = true
						orb.CFrame = AWAY
						enable(jets, true)
						blast:Emit(4)
						shakeCamera(1)
						rupture(floor, W * 0.75)
					end
					shakeCamera(0.3)
					local reach = H * 2.6
					local hit = Workspace:Raycast(a, dir * reach, rayParams)
					local fly = math.clamp((if hit then hit.Distance * 1.05 else reach * 0.7) / speed, 0.15, 1.4)
					if now > jetAt then
						jetAt = now + 0.12
						for _, e in jets do
							e.Lifetime = NumberRange.new(fly * 0.85, fly)
						end
					end
					local arrived = hit ~= nil and tb - CHARGE > fly * 0.8
					enable(splash, arrived)
					if hit and arrived then
						hitSpot.CFrame = CFrame.new(hit.Position)
						if not landed then
							landed = true
							rupture(hit.Position, H * 0.8)
							shakeCamera(0.8)
						end
						if now > nextSpike then
							nextSpike = now + 0.1 / detail
							spike(hit.Position)
						end
					end
				end
			end
		end

		-- roar and slam
		local tr, ts = now - started.Roar, now - started.Slam
		if tr < 0.1 then
			roarRings = 0
		elseif tr > 0.35 and tr < 1.6 and tr > 0.35 + roarRings * 0.22 then
			roarRings += 1
			blast:Emit(2)
			shakeCamera(0.7)
			if roarRings == 1 then
				shock.CFrame = CFrame.new(floor + Vector3.new(0, 0.3, 0))
				shockRing:Emit(2)
				shockDust:Emit(14)
			end
		end
		if ts < 0.1 then
			slamDone = false
		elseif ts >= 0.8 and not slamDone then
			slamDone = true
			rupture(floor + (body.CFrame.LookVector * Vector3.new(1, 0, 1)) * H * 0.2, W * 0.9)
			shakeCamera(1.2)
		end

		-- the aura answers to all of it
		local goal = if model:GetAttribute("Power") or model:GetAttribute("Open") then 1 else 0
		if active then
			goal = math.max(goal, if tb < CHARGE then tb / CHARGE else 1)
		end
		if tr < 1.8 or ts < 1.1 then
			goal = math.max(goal, 0.8)
		end
		power = goal + (power - goal) * math.exp(-5 * dt)
		if power < 0.02 and goal == 0 then
			power = 0
		end
		local stepped = math.floor(power * 6 + 0.5) / 6 -- in six steps, not on every frame
		if stepped ~= shownPower or changed then
			shownPower = stepped
			for _, k in steady do
				local r = (k.rate + k.extra * stepped) * detail
				if k.e.Rate ~= r then
					k.e.Rate = r
				end
			end
			for _, g in glowing do
				g.skin.EmissiveStrength = g.base * (1 + 0.8 * stepped)
			end
		end
		if now > lightAt then
			lightAt = now + 0.06
			light.Brightness = 0.6 + math.sin(now * 2) * 0.1 + FX.flicker * math.noise(now * 9) * 0.6 + 0.6 * power
		end

		ring.CFrame = CFrame.new(floor)
		if wrap then
			wrap.CFrame = bones[1].TransformedWorldCFrame * wrapOffset
		end
		waist.CFrame = CFrame.new(floor + Vector3.new(0, H * 0.3, 0))
		for i in shards do
			local a = (i / #shards + now * FX.spin) * 2 * math.pi
			local y = H * (0.45 + FX.bob * math.sin(a * 3 + now))
			shardCF[i] = CFrame.new(floor + Vector3.new(math.cos(a) * radius, y, math.sin(a) * radius)) * CFrame.Angles(now + i, now * 0.7 + i, 0)
			place(shards[i], shardCF[i])
		end
	end
	if #moving > 0 then
		Workspace:BulkMoveTo(moving, movingCF, Enum.BulkMoveMode.FireCFrameChanged)
	end
end)

local shakeName = "VoxelShake" .. tostring(rng:NextInteger(1, 1e9))
RunService:BindToRenderStep(shakeName, Enum.RenderPriority.Camera.Value + 1, function(dt: number)
	if trauma > 0.01 then
		local camera, t, k = Workspace.CurrentCamera, os.clock() * 22, trauma * trauma
		camera.CFrame *= CFrame.new(math.noise(t, 1) * k * 0.9, math.noise(t, 2) * k * 0.9, 0)
			* CFrame.Angles(math.noise(t, 3) * k * 0.03, math.noise(t, 4) * k * 0.03, math.noise(t, 5) * k * 0.04)
		trauma = math.max(0, trauma - dt * 1.6)
	end
end)
script.Destroying:Connect(function()
	link:Disconnect()
	RunService:UnbindFromRenderStep(shakeName)
end)

-- First-person weapon with a sheath. Run in Edit mode, with both models (already set up) in the Workspace.
local ITEM, SHEATH = "Katana", "Saya"
local SCALE = 0.62 -- size in the hand: 1 keeps the size they were modelled at
local GRIP = 1.05 -- studs (as modelled) from the bottom of the handle to the right hand
local ICON = "" -- picture in the hotbar; "rbxthumb://type=Asset&id=YOUR_MODEL_ID&w=150&h=150" uses the thumbnail of your model
local FIRST_PERSON = [==[
-- First person of one weapon: arms, sheath, draw, swings and fire. Runs only for the player who carries it.
-- You keep walking and looking around all the time: the gaze is a turn added after the camera has moved and taken away
-- before it moves again, so it never fights the mouse.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local tool = script.Parent
local player = Players.LocalPlayer
local world = tool:WaitForChild("Katana")
local store = ReplicatedStorage:WaitForChild("KatanaFire")

local S = store:GetAttribute("Scale")
local GRIP = store:GetAttribute("Grip") * S
local GUARD, TIP = 1.5 * S, 6.6 * S -- heights on the model, from the end of the handle
local LENGTH = TIP - GUARD
local FOV = 70
local GAZE = 0.6 -- how much the eyes follow the blade while it is drawn: 0 nothing, 1 always centred
local CLICK, PULL, OUT, REST = 0.42, 0.55, 0.95, 2.1 -- the thumb frees it, it starts to slide, it leaves the sheath, ready
local HOT, LAVA, EMBER = Color3.fromRGB(255, 226, 120), Color3.fromRGB(255, 110, 24), Color3.fromRGB(150, 26, 12)
local OWN = {
	wisp = "rbxassetid://130070555096345",
	ring = "rbxassetid://140585586634848",
}
local SOFT = "rbxasset://textures/particles/smoke_main.dds"
local FIRE = "rbxasset://textures/particles/fire_main.dds"
local studs = world:GetAttribute("StudTexture") or ""

-- ---------- poses: where the right hand is, where the blade points, where its back looks ----------
-- in view space: +X right, +Y up, -Z forward
local function pose(p: Vector3, blade: Vector3, back: Vector3): CFrame
	local y = blade.Unit
	local x = (back - y * back:Dot(y)).Unit
	return CFrame.fromMatrix(p, x, y)
end
local V = Vector3.new
local SIDE = V(-1, 0.1, 0.3).Unit -- direction of the blade while it is in the sheath
local HIP = V(0.25, -0.62, -1.75)
local DOWN = V(0, -1, 0)
local rest = pose(V(1.05, -1.02, -1.95), V(-0.14, 0.8, -0.62), V(0.3, 0.35, 0.9))

-- { second, pose, kind }: "in" is a straight pull that speeds up; "still" comes to rest on the pose; the others are flown
-- through without a corner, which is what makes the cut one clean arc
local DRAW = {
	{ 0, pose(HIP + V(-0.1, -1.5, 0.1), SIDE, DOWN), "still" },
	{ 0.32, pose(HIP, SIDE, DOWN), "still" },
	{ CLICK - 0.02, pose(HIP, SIDE, DOWN), "still" },
	{ CLICK + 0.04, pose(HIP - SIDE * 0.16, SIDE, DOWN), "still" },
	{ PULL, pose(HIP - SIDE * 0.18, SIDE, DOWN), "still" },
	{ OUT, pose(HIP - SIDE * (LENGTH - 0.95), SIDE, DOWN), "in" },
	{ 1.1, pose(V(1.65, -0.1, -2.35), V(-0.45, 1, -0.1), V(0.6, -0.1, 0.8)) },
	{ 1.36, pose(V(0.55, -0.5, -2.25), V(0.2, 1, -0.3), V(0.1, 0.2, 1)), "still" },
	{ 1.66, pose(V(0.48, -0.54, -2.2), V(0.14, 1, -0.32), V(0.1, 0.2, 1)), "still" },
	{ REST, rest, "still" },
}
local SHEATHED = { -- the sheath, given as where the hand would be with the blade fully inside
	{ 0, DRAW[1][2], "still" },
	{ 0.32, DRAW[2][2], "still" },
	{ PULL, pose(HIP, SIDE, DOWN), "still" },
	{ OUT, pose(HIP + SIDE * 1.05 + V(0, -0.12, 0), SIDE, DOWN), "in" },
	{ 1.4, pose(V(-1.5, -3.2, -1.2), V(-0.6, -0.3, 0.6), DOWN), "still" },
}
local SWINGS = {
	{
		{ 0, rest, "still" },
		{ 0.1, pose(V(1.2, 0.05, -1.8), V(0.55, 0.95, 0.1), V(0.7, 0.7, 0.4)), "still" },
		{ 0.17, pose(V(0.75, 0, -2.25), V(0.25, 0.75, -0.75), V(0.8, 0.8, 0.3)) },
		{ 0.22, pose(V(0.1, -0.45, -2.3), V(-0.5, 0.2, -0.95), V(0.8, 0.8, 0)) },
		{ 0.32, pose(V(-0.75, -0.95, -1.95), V(-0.95, -0.35, -0.5), V(0.7, 0.9, 0)), "still" },
		{ 0.38, pose(V(-0.78, -0.98, -1.92), V(-0.95, -0.38, -0.46), V(0.7, 0.9, 0)), "still" },
		{ 0.66, rest, "still" },
	},
	{
		{ 0, rest, "still" },
		{ 0.12, pose(V(-0.6, -0.35, -1.95), V(-0.95, 0.45, -0.1), V(-1, 0.1, 0.5)), "still" },
		{ 0.19, pose(V(-0.15, -0.4, -2.3), V(-0.65, 0.3, -0.8), V(-1, 0.15, 0.2)) },
		{ 0.24, pose(V(0.5, -0.5, -2.35), V(0.3, 0.15, -1), V(-1, 0.15, 0)) },
		{ 0.34, pose(V(1.25, -0.65, -1.95), V(0.97, 0.25, -0.4), V(-0.8, 0.2, -0.3)), "still" },
		{ 0.4, pose(V(1.27, -0.67, -1.93), V(0.97, 0.28, -0.36), V(-0.8, 0.2, -0.3)), "still" },
		{ 0.7, rest, "still" },
	},
}
local PULLED = 1.8
local function speed(track, i: number, what): Vector3
	local k = track[i]
	if k[3] == "still" or not track[i + 1] then
		return Vector3.zero
	end
	local from, to = track[i - 1], if k[3] == "in" then k else track[i + 1]
	return (what(to[2]) - what(from[2])) / (to[1] - from[1]) * (if k[3] == "in" then PULLED else 1)
end
local PARTS = {
	function(c: CFrame) return c.Position end,
	function(c: CFrame) return c.UpVector end,
	function(c: CFrame) return c.RightVector end,
}
local function at(track, t: number): CFrame
	for i = 2, #track do
		local a, b = track[i - 1], track[i]
		if t <= b[1] then
			local d = b[1] - a[1]
			local u = math.clamp((t - a[1]) / d, 0, 1)
			if b[3] == "in" then
				return a[2]:Lerp(b[2], u ^ PULLED)
			end
			local out = {}
			for n, what in PARTS do -- a cubic that leaves and arrives with the speed of each pose
				local u2, u3 = u * u, u * u * u
				out[n] = what(a[2]) * (2 * u3 - 3 * u2 + 1)
					+ speed(track, i - 1, what) * ((u3 - 2 * u2 + u) * d)
					+ what(b[2]) * (3 * u2 - 2 * u3)
					+ speed(track, i, what) * ((u3 - u2) * d)
			end
			return pose(out[1], out[2], out[3])
		end
	end
	return track[#track][2]
end
local function smooth(a: number, b: number, t: number): number
	local u = math.clamp((t - a) / (b - a), 0, 1)
	return u * u * (3 - 2 * u)
end

-- ---------- what is seen ----------
local view: Model? = nil
local katana, sheath, fire, arms, glowing
local stage -- the fire: emitters, light, trails

local function still(p: BasePart)
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
end
local function part(name: string): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Transparency = 1
	p.Size = V(0.1, 0.1, 0.1)
	still(p)
	p.Parent = view
	return p
end
local function emitter(parent: Instance, texture: string, props: { [string]: any }): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture = texture
	if texture == studs then
		e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4
		e.FlipbookMode = Enum.ParticleFlipbookMode.Random
	elseif string.find(texture, "rbxassetid") then
		e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2
		e.FlipbookMode = Enum.ParticleFlipbookMode.Random
	end
	e.Enabled = false
	e.LightEmission, e.LightInfluence = 0.25, 0 -- more than this turns fire white against a bright sky
	for k, v in props do
		(e :: any)[k] = v
	end
	e.Parent = parent
	return e
end
local function seq(...: number): NumberSequence
	local v, n = { ... }, select("#", ...)
	local keys = {}
	for i, x in v do
		table.insert(keys, NumberSequenceKeypoint.new((i - 1) / (n - 1), x))
	end
	return NumberSequence.new(keys)
end
local HEAT = ColorSequence.new({
	ColorSequenceKeypoint.new(0, HOT),
	ColorSequenceKeypoint.new(0.35, LAVA),
	ColorSequenceKeypoint.new(1, EMBER),
})

local function buildFire()
	local blade = part("Blade")
	local box = { Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume }
	local function along(texture, props)
		for k, v in box do
			props[k] = v
		end
		return emitter(blade, texture, props)
	end
	local steady = {
		{ 80, along(OWN.wisp, { Color = HEAT, Lifetime = NumberRange.new(0.22, 0.42), Speed = NumberRange.new(0.1, 0.5), Acceleration = V(0, 5, 0),
			Size = seq(0.22, 0.5, 0.06), Transparency = seq(0.3, 0.1, 1), Brightness = 2, Rotation = NumberRange.new(-20, 20) }) },
		{ 50, along(FIRE, { Color = HEAT, Lifetime = NumberRange.new(0.18, 0.36), Speed = NumberRange.new(0.1, 0.4), Acceleration = V(0, 4, 0),
			Size = seq(0.26, 0.36, 0.04), Transparency = seq(0.5, 0.35, 1), Brightness = 2, Rotation = NumberRange.new(0, 360), LockedToPart = true }) },
		{ 22, along(studs, { Color = ColorSequence.new(HOT, LAVA), Lifetime = NumberRange.new(0.5, 1.1), Speed = NumberRange.new(0.3, 1.1), SpreadAngle = Vector2.new(180, 180),
			Acceleration = V(0, 2.2, 0), Drag = 1, Size = seq(0.055, 0.04, 0), Transparency = seq(0, 0, 0), RotSpeed = NumberRange.new(-200, 200), Brightness = 2.5, LightEmission = 0.1 }) },
		{ 8, along(SOFT, { Color = ColorSequence.new(LAVA, EMBER), Lifetime = NumberRange.new(0.3, 0.5), Speed = NumberRange.new(0), Size = seq(0.5, 0.75), Transparency = seq(1, 0.93, 1),
			LightEmission = 0.5, LockedToPart = true }) },
	}
	local tip = part("Tip")
	local burst = {
		{ 2, emitter(tip, OWN.ring, { Color = ColorSequence.new(HOT, LAVA), Lifetime = NumberRange.new(0.28, 0.34), Speed = NumberRange.new(0), Size = seq(0.2, 2.6, 3.4),
			Transparency = seq(0.1, 0.45, 1), Brightness = 3, LockedToPart = true, Rotation = NumberRange.new(0, 360) }) },
		{ 26, emitter(tip, studs, { Color = ColorSequence.new(HOT, LAVA), Lifetime = NumberRange.new(0.4, 0.9), Speed = NumberRange.new(3, 9), SpreadAngle = Vector2.new(180, 180),
			Acceleration = V(0, -9, 0), Drag = 2, Size = seq(0.11, 0.08, 0), RotSpeed = NumberRange.new(-400, 400), Brightness = 2.5, LightEmission = 0.1 }) },
		{ 34, along(OWN.wisp, { Color = HEAT, Lifetime = NumberRange.new(0.3, 0.6), Speed = NumberRange.new(0.5, 2), Acceleration = V(0, 7, 0), SpreadAngle = Vector2.new(40, 40),
			Size = seq(0.35, 1, 0.15), Transparency = seq(0.2, 0.15, 1), Brightness = 2.5 }) },
		{ 5, emitter(tip, SOFT, { Color = ColorSequence.new(HOT, LAVA), Lifetime = NumberRange.new(0.2, 0.3), Speed = NumberRange.new(0), Size = seq(0.6, 2.2), Transparency = seq(0.65, 1), LightEmission = 0.4 }) },
	}
	local mouth = part("Mouth")
	local sparks = emitter(mouth, studs, { Color = ColorSequence.new(HOT, LAVA), Lifetime = NumberRange.new(0.2, 0.5), Speed = NumberRange.new(2, 5), SpreadAngle = Vector2.new(50, 50),
		EmissionDirection = Enum.NormalId.Bottom, Acceleration = V(0, -12, 0), Size = seq(0.05, 0.03, 0), Brightness = 3, LightEmission = 0.4, Rate = 90 })
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Shadows = LAVA, 12, 0, false
	light.Parent = blade
	local trails = {}
	for i, w in { { 0.2, 1, EMBER, EMBER, 0.16, 0.6 }, { 0.55, 1, LAVA, EMBER, 0.2, 0.45 }, { 0.9, 1, HOT, LAVA, 0.26, 0 } } do
		local a, b = Instance.new("Attachment"), Instance.new("Attachment")
		a.Name, b.Name = "From" .. i, "To" .. i
		a.Parent, b.Parent = tip, tip
		a.Position, b.Position = V(0, -(1 - w[1]) * LENGTH, 0), V(0, 0, 0)
		local t = Instance.new("Trail")
		t.Attachment0, t.Attachment1 = a, b
		t.Color = ColorSequence.new(w[3], w[4])
		t.Transparency = seq(w[6], 0.7, 1)
		t.Lifetime, t.LightEmission, t.LightInfluence, t.Brightness = w[5], 0.1, 0, 2
		t.FaceCamera, t.MinLength, t.Enabled = false, 0.02, false
		t.Parent = tip
		table.insert(trails, t)
	end
	return { blade = blade, tip = tip, mouth = mouth, steady = steady, burst = burst, sparks = sparks, light = light, trails = trails }
end

local function buildArms()
	local character = player.Character
	local made = { Right = {}, Left = {} }
	for side, list in made do
		for i, name in { "Hand", "LowerArm", "UpperArm" } do
			local source = character and character:FindFirstChild(side .. name)
			if source and source:IsA("BasePart") then
				local p = source:Clone()
				for _, d in p:GetDescendants() do
					if not d:IsA("SurfaceAppearance") and not d:IsA("SpecialMesh") and not d:IsA("WrapTarget") then
						pcall(d.Destroy, d)
					end
				end
				p.Size = V(0.34, if i == 1 then 0.26 elseif i == 2 then 1 else 1.1, 0.34)
				p.LocalTransparencyModifier = 0
				p.Transparency = source.Transparency
				still(p)
				p.Parent = view
				list[i] = p
			end
		end
	end
	if character then -- the sleeves of the shirt need a Humanoid next to the arms
		local h = Instance.new("Humanoid")
		h.RigType = Enum.HumanoidRigType.R15
		h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		h.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		h.EvaluateStateMachine = false
		h.Parent = view
		for _, c in { "Shirt", "BodyColors" } do
			local s = character:FindFirstChildOfClass(c)
			if s then
				s:Clone().Parent = view
			end
		end
	end
	return made
end
local function reach(list, hand: CFrame, shoulder: Vector3)
	local u = (shoulder - hand.Position).Unit
	local x = u:Cross(hand.UpVector)
	x = if x.Magnitude > 0.05 then x.Unit else hand.RightVector
	local spot = hand.Position - u * 0.02
	for i, l in { 0, 0.6, 1.6 } do
		if list[i] then
			list[i].CFrame = CFrame.fromMatrix(spot + u * l, x, u)
		end
	end
end

local function build()
	view = Instance.new("Model")
	view.Name = "FirstPerson"
	fire = buildFire()
	arms = buildArms()
	view.Parent = Workspace.CurrentCamera
end
-- made once and kept out of sight under the map: made on every draw, they would still be loading when the hand pulls
local function prepare()
	katana, sheath = store.Katana:Clone(), store.Saya:Clone()
	glowing = {}
	for _, m in { katana, sheath } do
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				d.CanCollide, d.CanQuery, d.CanTouch, d.CastShadow = false, false, false, false
				d.Anchored = d == m.PrimaryPart
			elseif d:IsA("SurfaceAppearance") and m == katana and d.EmissiveStrength > 1.5 then
				table.insert(glowing, { skin = d, base = d.EmissiveStrength })
			end
		end
		m.Name = "KatanaView"
		m.Parent = Workspace.CurrentCamera
	end
end
for _, left in Workspace.CurrentCamera:GetChildren() do -- of the last life
	if left.Name == "KatanaView" or left.Name == "FirstPerson" then
		left:Destroy()
	end
end
prepare()
local function park()
	local at_ = Workspace.CurrentCamera.CFrame.Position - V(0, 60, 0)
	katana.PrimaryPart.CFrame, sheath.PrimaryPart.CFrame = CFrame.new(at_), CFrame.new(at_ + V(3, 0, 0))
end
park()

-- ---------- play ----------
local started, swing, swingAt, queued = -1, nil, -1, false
local lit, burned, clicked, cut = false, false, false, false
local saved: CFrame? = nil
local look, sway = Vector2.zero, Vector2.zero
local lastLook = nil
local stride, pace, kick = 0, 0, 0
local which = 0

local function emit(list, k: number)
	for _, b in list do
		b[2]:Emit(math.ceil(b[1] * k))
	end
end
local function restore()
	if saved then
		Workspace.CurrentCamera.CFrame = saved
		saved = nil
	end
end

local function frame(dt: number)
	local camera = Workspace.CurrentCamera
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not view or not root then
		return
	end
	for _, d in tool:GetDescendants() do -- the one other players see; here the arms and blade of this script are seen
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = 1
		end
	end
	local now = os.clock()
	local t = now - started
	saved = camera.CFrame

	-- hand
	local hand = at(DRAW, t)
	local s = if swing then now - swingAt else 0
	if swing then
		hand = at(swing, s)
		if s > swing[#swing][1] then
			swing = nil
		end
	end
	-- it breathes, follows the steps and lags behind the mouse
	local v = root.AssemblyLinearVelocity
	pace += (math.clamp(Vector2.new(v.X, v.Z).Magnitude / 16, 0, 1.4) - pace) * (1 - math.exp(-dt * 8))
	stride += dt * 9.5 * math.max(pace, 0.12)
	local dir = saved.LookVector
	if lastLook then
		local turn = saved:VectorToObjectSpace(dir - lastLook)
		sway = sway:Lerp(Vector2.new(math.clamp(turn.X, -0.1, 0.1), math.clamp(turn.Y, -0.1, 0.1)) * 2.2, 1 - math.exp(-dt * 10))
	end
	lastLook = dir
	local settle = smooth(0.9, REST, t)
	local bob = CFrame.new(
		math.sin(stride) * 0.05 * pace * (0.4 + 0.6 * settle) - sway.X,
		-math.abs(math.cos(stride)) * 0.06 * pace + math.sin(now * 1.6) * 0.012 - sway.Y,
		0
	) * CFrame.Angles(sway.Y * 0.5, -sway.X * 0.6, math.sin(stride) * 0.012 * pace)
	local base = saved * bob

	local grip = base * hand
	katana.PrimaryPart.CFrame = grip * CFrame.new(0, -GRIP, 0)
	local cover = at(SHEATHED, t)
	local inside = t < 1.4
	sheath.PrimaryPart.CFrame = if inside then base * cover * CFrame.new(0, -GRIP, 0) else base * CFrame.new(0, -60, 0)

	-- arms: the left hand holds the sheath and takes it away
	local left = cover * CFrame.new(0, GUARD + 0.95 - GRIP, 0)
	reach(arms.Right, grip, (base * CFrame.new(0.95, -2.1, 0.1)).Position)
	reach(arms.Left, base * left, (base * CFrame.new(-0.75, -2.1, 0)).Position)

	-- how much of the blade is out, in studs: the fire follows it
	local out = if t >= OUT then LENGTH else math.clamp((hand.Position - cover.Position):Dot(-SIDE), 0, LENGTH)
	local bladeRoot = katana.PrimaryPart.CFrame
	local function onBlade(h: number): CFrame -- the blade leans back as it goes up
		local k = math.max(0, (h - GUARD) / LENGTH)
		return bladeRoot * CFrame.new(0.6 * S * k ^ 1.8, h, 0)
	end
	local low, high = GUARD + 0.15, GUARD + math.max(out - 0.05, 0.2)
	local a, b = onBlade(low).Position, onBlade(high).Position
	fire.blade.Size = V(0.12, math.max((b - a).Magnitude, 0.1), 0.06)
	fire.blade.CFrame = CFrame.fromMatrix((a + b) / 2, bladeRoot.RightVector, (b - a).Unit)
	fire.tip.CFrame = onBlade(TIP - 0.05)
	fire.mouth.CFrame = base * cover * CFrame.new(0, GUARD - GRIP + 0.1, 0)

	local share = out / LENGTH
	local pulse = 0.85 + 0.15 * math.sin(now * 5) + 0.08 * math.sin(now * 23)
	kick *= math.exp(-dt * 6)
	local slashing = swing ~= nil and s > 0.1 and s < 0.34
	for _, e in fire.steady do
		e[2].Rate = e[1] * share * (1 + kick * 1.5 + (if slashing then 3 else 0))
		e[2].Enabled = t > PULL and share > 0.08
		e[2].LockedToPart = t > 1.5 and not slashing -- left in the air only by a cut: walking, they would hit the eyes
	end
	fire.sparks.Enabled = t > PULL and t < OUT
	fire.light.Brightness = (0.9 * share * pulse + kick * 1.2) * smooth(CLICK, OUT, t)
	for _, g in glowing do -- in steps: writing it on every frame is what stutters
		local e = math.floor(g.base * (0.25 + 0.75 * share * pulse + kick * 0.8) * 4 + 0.5) / 4
		if g.now ~= e then
			g.now = e
			g.skin.EmissiveStrength = e
		end
	end
	for _, tr in fire.trails do
		tr.Enabled = slashing or (t > OUT - 0.06 and t < 1.4)
	end

	-- moments
	if t > CLICK and not clicked then
		clicked = true
		fire.sparks:Emit(10)
		kick = 0.15
	end
	if t > PULL + 0.15 and not lit then
		lit = true
		world:SetAttribute("Power", true)
	end
	if t > OUT and not burned then
		burned = true
		kick = 1
		emit(fire.burst, 1)
	end
	if swing and s > 0.2 and not cut then
		cut = true
		kick = math.max(kick, 0.5)
		emit({ fire.burst[3] }, 0.5)
	end

	-- the gaze goes after the blade: the hilt first, the middle once it is out, up with it, then back to the front
	local goal = Vector2.zero
	local want = smooth(0.12, 0.4, t) * (1 - smooth(1.6, REST, t)) * GAZE
	if want > 0 or swing then
		local f = hand * CFrame.new(0, GUARD - GRIP + LENGTH * 0.45 * smooth(PULL, 1.1, t), 0)
		local p = f.Position
		goal = Vector2.new(math.atan2(-p.X, -p.Z), math.atan2(p.Y, Vector2.new(p.X, p.Z).Magnitude))
		goal = Vector2.new(math.clamp(goal.X, -0.7, 0.7), math.clamp(goal.Y, -0.45, 0.45)) * (if swing then 0.09 * math.sin(math.pi * math.min(s / 0.6, 1)) else want)
	end
	look = look:Lerp(goal, 1 - math.exp(-dt * (if t < REST then 11 else 16)))
	local shake = kick ^ 2 * 0.012
	camera.CFrame = saved
		* CFrame.Angles(0, look.X, 0)
		* CFrame.Angles(look.Y + shake * math.sin(now * 71), shake * math.sin(now * 83), look.X * 0.12)
	camera.FieldOfView = FOV + kick * 5
end

local function putAway()
	RunService:UnbindFromRenderStep("KatanaRestore")
	RunService:UnbindFromRenderStep("KatanaView")
	restore()
	world:SetAttribute("Power", false)
	Workspace.CurrentCamera.FieldOfView = FOV
	if view then
		view:Destroy()
		view = nil
		park()
	end
end

tool.Equipped:Connect(function()
	putAway()
	build()
	started, swing = os.clock(), nil
	lit, burned, clicked = false, false, false
	look, sway, lastLook, kick = Vector2.zero, Vector2.zero, nil, 0
	world:SetAttribute("Draw", started)
	RunService:BindToRenderStep("KatanaRestore", Enum.RenderPriority.Input.Value - 1, restore)
	RunService:BindToRenderStep("KatanaView", Enum.RenderPriority.Last.Value - 1, frame)
end)
tool.Unequipped:Connect(putAway)
tool.AncestryChanged:Connect(function() -- dying takes the tool away without unequipping it
	if view and tool.Parent ~= player.Character then
		putAway()
	end
end)
script.Destroying:Connect(function()
	putAway()
	katana:Destroy()
	sheath:Destroy()
end)

tool.Activated:Connect(function()
	local now = os.clock()
	if now - started < 1.7 or (swing and now - swingAt < 0.42) then
		return
	end
	which = which % #SWINGS + 1
	swing, swingAt, cut = SWINGS[which], now, false
	world:SetAttribute("Attack", now)
end)
]==]
local SERVER = [==[
-- Tells the other players about a swing. Damage belongs here too: check the distance and the time between hits.
local tool = script.Parent
local last = 0
tool.Activated:Connect(function()
	if os.clock() - last < 0.4 then
		return
	end
	last = os.clock()
	local anim = Instance.new("StringValue")
	anim.Name = "toolanim"
	anim.Value = "Slash"
	anim.Parent = tool
	tool:SetAttribute("Swing", workspace:GetServerTimeNow())
end)
]==]
local OTHERS = [==[
-- What everybody else sees and hears: the blade burning in the hand of its owner. One script for every katana.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local store = script.Parent
local function follow(tool)
	if tool:FindFirstAncestorOfClass("StarterPack") then
		return
	end
	local model = tool:WaitForChild("Katana")
	local blade = model:WaitForChild("Fire")
	local sound = store:FindFirstChild("VoxelSFX")
	if sound and not model:FindFirstChild("VoxelSFX") then
		sound = sound:Clone()
		sound.Parent = model
		sound.Enabled = true
	end
	local function mine(): boolean
		return Players:GetPlayerFromCharacter(tool.Parent) == Players.LocalPlayer
	end
	local function refresh()
		local shown = Players:GetPlayerFromCharacter(tool.Parent) ~= nil and not mine()
		for _, e in blade:GetChildren() do
			if e:IsA("ParticleEmitter") or e:IsA("Light") then
				e.Enabled = shown
			end
		end
		if not mine() then
			if shown then
				model:SetAttribute("Draw", os.clock())
			end
			model:SetAttribute("Power", shown)
		end
	end
	tool.AncestryChanged:Connect(refresh)
	refresh()
	tool:GetAttributeChangedSignal("Swing"):Connect(function()
		if not mine() then
			model:SetAttribute("Attack", os.clock())
		end
	end)
end
CollectionService:GetInstanceAddedSignal("FireKatana"):Connect(follow)
for _, tool in CollectionService:GetTagged("FireKatana") do
	task.spawn(follow, tool)
end
]==]

local function clean(m)
	local c = m:Clone()
	for _, d in c:GetDescendants() do
		if d:IsA("PackageLink") or d:IsA("AnimationController") or (d:IsA("Folder") and d.Name == "InitialPoses") or d:IsA("LuaSourceContainer") then
			d:Destroy()
		end
	end
	c:ScaleTo(SCALE)
	return c
end
local item, cover = workspace:FindFirstChild(ITEM), workspace:FindFirstChild(SHEATH)
local old = game.ReplicatedStorage:FindFirstChild("KatanaFire")
if not item and old then item, cover = old.Katana, old.Saya end
assert(item and cover, "models missing")
local store = Instance.new("Folder")
store.Name = "KatanaFire"
store:SetAttribute("Scale", SCALE)
store:SetAttribute("Grip", GRIP)
local a, b = clean(item), clean(cover)
a.Name, b.Name = "Katana", "Saya"
a.Parent, b.Parent = store, store

local tool = Instance.new("Tool")
tool.Name, tool.ToolTip, tool.TextureId, tool.CanBeDropped = "Katana", "Katana de fuego", ICON, false
local handle = Instance.new("Part")
handle.Name, handle.Size, handle.Transparency, handle.CanCollide, handle.Massless = "Handle", Vector3.new(0.3, 0.8, 0.3), 1, false, true
local model = a:Clone()
handle.CFrame = model.PrimaryPart.CFrame * CFrame.new(0, GRIP * SCALE, 0)
handle.Parent = tool
for _, p in model:GetDescendants() do
	if p:IsA("BasePart") then
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, false, true
	end
end
model.Parent = tool
local weld = Instance.new("WeldConstraint")
weld.Part0, weld.Part1, weld.Parent = handle, model.PrimaryPart, handle
tool.Grip = CFrame.Angles(0, math.rad(-90), 0) * CFrame.Angles(math.rad(15), 0, 0)
local flame = Instance.new("Part")
flame.Name, flame.Size, flame.Transparency, flame.CanCollide, flame.CanQuery, flame.CanTouch, flame.Massless = "Fire", Vector3.new(0.12, 5 * SCALE, 0.06), 1, false, false, false, true
flame.CFrame = model.PrimaryPart.CFrame * CFrame.new(0.2 * SCALE, 4 * SCALE, 0)
flame.Parent = model
local w2 = Instance.new("WeldConstraint")
w2.Part0, w2.Part1, w2.Parent = handle, flame, flame
local e = Instance.new("ParticleEmitter")
e.Texture, e.FlipbookLayout, e.FlipbookMode = "rbxassetid://130070555096345", Enum.ParticleFlipbookLayout.Grid2x2, Enum.ParticleFlipbookMode.Random
e.Color = ColorSequence.new(Color3.fromRGB(255, 190, 70), Color3.fromRGB(190, 34, 16))
e.Shape, e.ShapeStyle = Enum.ParticleEmitterShape.Box, Enum.ParticleEmitterShapeStyle.Volume
e.Size, e.Transparency = NumberSequence.new(0.6, 0.1), NumberSequence.new(0.3, 1)
e.Lifetime, e.Speed, e.Acceleration, e.Rate, e.LightEmission, e.Brightness, e.Enabled = NumberRange.new(0.3, 0.6), NumberRange.new(0.2, 1), Vector3.new(0, 3, 0), 60, 0.2, 2, false
e.Parent = flame
local l = Instance.new("PointLight")
l.Color, l.Range, l.Brightness, l.Enabled, l.Parent = Color3.fromRGB(255, 120, 30), 12, 0.7, false, flame
local function code(class, name, source, parent)
	local s = Instance.new(class)
	s.Name, s.Source, s.Parent = name, source, parent
	return s
end
code("LocalScript", "FirstPerson", FIRST_PERSON, tool)
code("Script", "Swing", SERVER, tool)
local o = Instance.new("Script")
o.Name, o.RunContext, o.Source, o.Parent = "Others", Enum.RunContext.Client, OTHERS, store
tool:AddTag("FireKatana")
local sound = old and old:FindFirstChild("VoxelSFX")
if sound then sound.Parent = store end

if old then old:Destroy() end
store.Parent = game.ReplicatedStorage
local was = game.StarterPack:FindFirstChild("Katana")
if was then was:Destroy() end
tool.Parent = game.StarterPack
if item.Parent == workspace then item:Destroy() cover:Destroy() end
game.StarterPlayer.CameraMode = Enum.CameraMode.LockFirstPerson
return "ok "..#FIRST_PERSON
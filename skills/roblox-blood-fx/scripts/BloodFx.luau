-- BloodFx: ModuleScript in ReplicatedStorage. Client only.
-- LocalScript: require(game.ReplicatedStorage.BloodFx).start()

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local BloodFx = {
	Color = Color3.fromRGB(140, 8, 16),
	-- Built-in texture. For crisper drops use your own plain white circle; it gets tinted.
	Texture = "rbxasset://textures/particles/smoke_main.dds",
	SplatLife = 12, -- seconds before a splat starts to fade
	FadeTime = 2,
}

local RANK = { Off = 0, Low = 1, Full = 2 }
local LIMITS = {
	[1] = { particles = 10, splats = 1, alive = 20 },
	[2] = { particles = 28, splats = 4, alive = 60 },
}
local EMITTERS = 12
local REACH = 12 -- studs a drop can fly before it finds a surface
local HEAVY = 0.4 -- intensity needed to leave a splat

local rng = Random.new()
local folder
local emitters = {}
local nextEmitter = 0
local splats = {}
local nextSplat = 0
local started = false

local function currentLimits()
	local own = RANK[Players.LocalPlayer:GetAttribute("BloodLevel")] or 2
	local cap = RANK[ReplicatedStorage:GetAttribute("BloodMax")] or 2
	local rank = math.min(own, cap)
	if rank == 0 then
		return nil
	end
	if UserInputService.TouchEnabled and not UserInputService.MouseEnabled then
		rank = 1
	end
	return LIMITS[rank]
end

local function getEmitter()
	nextEmitter = nextEmitter % EMITTERS + 1
	local entry = emitters[nextEmitter]
	if entry then
		return entry
	end

	local attachment = Instance.new("Attachment")
	attachment.Name = "BloodFx"

	local emitter = Instance.new("ParticleEmitter")
	emitter.Enabled = false
	emitter.EmissionDirection = Enum.NormalId.Front
	emitter.SpreadAngle = Vector2.new(28, 28)
	emitter.Speed = NumberRange.new(10, 24)
	emitter.Lifetime = NumberRange.new(0.3, 0.65)
	emitter.Acceleration = Vector3.new(0, -60, 0)
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.LightEmission = 0
	emitter.LightInfluence = 1
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.35),
		NumberSequenceKeypoint.new(1, 0.08),
	})
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.7, 0.1),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Parent = attachment
	attachment.Parent = workspace.Terrain

	entry = { attachment = attachment, emitter = emitter }
	emitters[nextEmitter] = entry
	return entry
end

local function newSplat()
	local part = Instance.new("Part")
	part.Name = "BloodSplat"
	part.Shape = Enum.PartType.Cylinder
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Parent = folder
	return { part = part, use = 0 }
end

local function placeSplat(position, normal, diameter, alive)
	nextSplat = nextSplat % alive + 1
	-- The limit may have dropped (Full to Low): remove what is above it.
	for index = #splats, alive + 1, -1 do
		splats[index].use = splats[index].use + 1
		splats[index].part:Destroy()
		table.remove(splats, index)
	end

	local splat = splats[nextSplat]
	if not splat then
		-- Slots fill in order, so append and keep the index in step.
		splat = newSplat()
		table.insert(splats, splat)
		nextSplat = #splats
	end
	splat.use = splat.use + 1
	local use = splat.use
	local part = splat.part
	if splat.fade then
		splat.fade:Cancel() -- an old fade would hide the reused splat
		splat.fade = nil
	end

	-- A cylinder is flat along X, so X follows the surface normal.
	local helper = math.abs(normal.Y) > 0.9 and Vector3.xAxis or Vector3.yAxis
	local side = normal:Cross(helper).Unit
	-- Small different heights stop overlapping splats from flickering.
	local lift = 0.02 + nextSplat * 0.001
	part.CFrame = CFrame.fromMatrix(position + normal * lift, normal, side)
	part.Color = BloodFx.Color
	part.Transparency = 0.05
	part.Size = Vector3.new(0.05, diameter * 0.3, diameter * 0.3)
	TweenService:Create(part, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.05, diameter, diameter),
	}):Play()

	task.delay(BloodFx.SplatLife, function()
		if splat.use == use then
			splat.fade = TweenService:Create(part, TweenInfo.new(BloodFx.FadeTime), { Transparency = 1 })
			splat.fade:Play()
		end
	end)
end

local function throwSplats(victim, position, direction, intensity, limits)
	local ignore = { folder }
	if victim then
		table.insert(ignore, victim)
	end
	if Players.LocalPlayer.Character then
		table.insert(ignore, Players.LocalPlayer.Character)
	end

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	params.IgnoreWater = true
	params.RespectCanCollide = true

	for _ = 1, math.max(1, math.floor(limits.splats * intensity + 0.5)) do
		local spread = rng:NextUnitVector() * 0.5
		local ray = (direction + spread + Vector3.new(0, -0.9, 0)) * REACH
		local result = workspace:Raycast(position, ray, params)
		if result and result.Instance.Anchored then
			local diameter = rng:NextNumber(0.7, 1.6) * (0.6 + intensity)
			placeSplat(result.Position, result.Normal, diameter, limits.alive)
		end
	end
end

-- Draws one burst. direction points from the attacker to the victim.
function BloodFx.burst(victim, position, direction, intensity)
	local limits = currentLimits()
	if not limits then
		return
	end
	if direction.Magnitude < 0.01 then
		direction = Vector3.yAxis
	end
	direction = direction.Unit

	local entry = getEmitter()
	-- lookAt fails when the direction is parallel to its up vector.
	local up = math.abs(direction.Y) > 0.99 and Vector3.xAxis or Vector3.yAxis
	entry.attachment.WorldCFrame = CFrame.lookAt(position, position + direction, up)
	entry.emitter.Color = ColorSequence.new(BloodFx.Color)
	entry.emitter.Texture = BloodFx.Texture
	entry.emitter:Emit(math.max(3, math.floor(limits.particles * intensity)))

	if intensity >= HEAVY then
		throwSplats(victim, position, direction, intensity, limits)
	end
end

function BloodFx.start()
	if started then
		return
	end
	started = true

	folder = Instance.new("Folder")
	folder.Name = "BloodFx"
	folder.Parent = workspace

	ReplicatedStorage:WaitForChild("BloodFxEvent").OnClientEvent:Connect(BloodFx.burst)
end

return BloodFx

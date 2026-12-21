--!strict
-- Senses: NPCs that notice players gradually by sight, and hear noises. Run it on the server.
--
--   local guard = Senses.new(npcModel, {
--       onNoticed = function(target) chase(target) end,
--       onHeard = function(position) investigate(position) end,
--   })
--   guard:start(function() return playerCharacters() end)
--   Senses.makeNoise(position, 40, character)
--
-- Sight is a meter from 0 to 1 for every target. It fills faster close up and straight ahead, slower far away, in the
-- corner of the eye, or when only part of the target shows. Out of sight it holds for a moment, then drains.

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local Senses = {}
Senses.__index = Senses

export type Config = {
	range: number?, -- how far it can see, in studs
	nearRange: number?, -- closer than this, the meter fills faster
	directAngle: number?, -- degrees from straight ahead that count as looking right at you
	edgeAngle: number?, -- degrees from straight ahead where sight ends
	noticeTime: number?, -- seconds to fill the meter at nearRange, straight ahead, fully visible
	nearMultiplier: number?, -- fill speed at 0 studs
	farMultiplier: number?, -- fill speed at full range
	edgeMultiplier: number?, -- fill speed at edgeAngle
	holdTime: number?, -- seconds the meter holds after losing sight
	drainTime: number?, -- seconds to drain a full meter
	suspiciousAt: number?, -- meter level that calls onSuspicious
	hearing: number?, -- 1 = normal, 0 = deaf
	wallMuffle: number?, -- how much of a noise's radius is left after each wall
	stepsPerSecond: number?,
	seeThroughTag: string?, -- parts with this tag never block sight
	onChanged: ((target: Model, meter: number) -> ())?,
	onSuspicious: ((target: Model, position: Vector3) -> ())?,
	onNoticed: ((target: Model, position: Vector3) -> ())?,
	onLost: ((target: Model, lastPosition: Vector3) -> ())?, -- a noticed or suspicious target's meter drained to 0
	onHeard: ((position: Vector3, strength: number, source: Instance?) -> ())?,
}

local DEFAULTS = {
	range = 60,
	nearRange = 12,
	directAngle = 25,
	edgeAngle = 60,
	noticeTime = 0.8,
	nearMultiplier = 2.5,
	farMultiplier = 0.35,
	edgeMultiplier = 0.35,
	holdTime = 1.5,
	drainTime = 4,
	suspiciousAt = 0.4,
	hearing = 1,
	wallMuffle = 0.5,
	stepsPerSecond = 10,
	seeThroughTag = "SeeThrough",
}

local BODY_POINTS = { "Head", "UpperTorso", "LeftFoot", "RightFoot" }
local MAX_LAYERS = 8
local MAX_STEP = 0.25 -- a lag spike must not count as a long, careful look

local active: { [any]: boolean } = {}

local function lerp(a: number, b: number, t: number): number
	return a + (b - a) * math.clamp(t, 0, 1)
end

-- How fast the meter fills per second for a fully visible target. Pure maths, so it is easy to tune and test.
function Senses.fillRate(config: any, distance: number, angle: number): number
	if distance > config.range or angle > config.edgeAngle then
		return 0
	end
	local byAngle = 1
	if angle > config.directAngle then
		byAngle = lerp(1, config.edgeMultiplier, (angle - config.directAngle) / (config.edgeAngle - config.directAngle))
	end
	local byDistance
	if distance < config.nearRange then
		byDistance = lerp(config.nearMultiplier, 1, distance / config.nearRange)
	else
		byDistance = lerp(1, config.farMultiplier, (distance - config.nearRange) / (config.range - config.nearRange))
	end
	return byAngle * byDistance / config.noticeTime
end

function Senses.new(npc: Model, config: Config?)
	local merged: any = table.clone(DEFAULTS)
	for key, value in (config or {}) :: any do
		merged[key] = value
	end
	local self = setmetatable({
		npc = npc,
		config = merged,
		_targets = {} :: { [Model]: any },
		_clock = 0,
	}, Senses) :: any
	active[self] = true
	self._destroying = npc.Destroying:Connect(function()
		self:destroy()
	end)
	return self
end

local function eyesOf(npc: Model): CFrame
	local head = npc:FindFirstChild("Head")
	return if head and head:IsA("BasePart") then head.CFrame else npc:GetPivot()
end

-- Counts the solid things between two points, up to limit.
local function layersBetween(self: any, from: Vector3, to: Vector3, ignore: { Instance }, limit: number): number
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local skip = table.clone(ignore)
	local blocked = 0
	for _ = 1, MAX_LAYERS do
		params.FilterDescendantsInstances = skip
		local hit = workspace:Raycast(from, to - from, params)
		if not hit then
			break
		end
		local part = hit.Instance
		if part == workspace.Terrain then
			-- Terrain is one object, so it can't be skipped to look further.
			return blocked + 1
		end
		local character = part:FindFirstAncestorWhichIsA("Model")
		local isBody = character ~= nil and character:FindFirstChildOfClass("Humanoid") ~= nil
		if not isBody and part.Transparency < 0.5 and not CollectionService:HasTag(part, self.config.seeThroughTag) then
			blocked += 1
			if blocked >= limit then
				break
			end
		end
		table.insert(skip, if isBody then character :: Instance else part)
	end
	return blocked
end

-- The share of the target's body (0 to 1) this NPC has a clear line to, ignoring range and angle.
function Senses.exposure(self: any, target: Model): number
	local eyes = eyesOf(self.npc).Position
	local points = {}
	for _, name in BODY_POINTS do
		local part = target:FindFirstChild(name)
		if part and part:IsA("BasePart") then
			table.insert(points, part.Position)
		end
	end
	if #points == 0 then
		table.insert(points, target:GetPivot().Position)
	end
	local clear = 0
	for _, point in points do
		if layersBetween(self, eyes, point, { self.npc, target }, 1) == 0 then
			clear += 1
		end
	end
	return clear / #points
end

local function seeingRate(self: any, target: Model): number
	local eyes = eyesOf(self.npc)
	local offset = target:GetPivot().Position - eyes.Position
	local flat = Vector3.new(offset.X, 0, offset.Z)
	local look = Vector3.new(eyes.LookVector.X, 0, eyes.LookVector.Z)
	local angle = if flat.Magnitude > 0.01 and look.Magnitude > 0.01 then math.deg(look:Angle(flat)) else 0
	local rate = Senses.fillRate(self.config, offset.Magnitude, angle)
	if rate <= 0 then
		return 0
	end
	-- Set the attribute "Visibility" on a character to make it harder (0.5) or impossible (0) to see.
	local visibility = target:GetAttribute("Visibility")
	rate *= if type(visibility) == "number" then visibility else 1
	return if rate > 0 then rate * Senses.exposure(self, target) else 0
end

local function call(callback: any, ...: any)
	if callback then
		task.spawn(callback, ...)
	end
end

function Senses.getMeter(self: any, target: Model): number
	local state = self._targets[target]
	return if state then state.meter else 0
end

-- One look around. start() does this for you.
function Senses.step(self: any, dt: number, targets: { Model })
	local config = self.config
	dt = math.min(dt, MAX_STEP)
	self._clock += dt
	local present: { [Model]: boolean } = {}
	for _, target in targets do
		present[target] = true
		local rate = seeingRate(self, target)
		local state = self._targets[target]
		if not state and rate > 0 then
			state = { meter = 0, seenAt = 0, position = Vector3.zero, suspicious = false, noticed = false }
			self._targets[target] = state
		end
		if state then
			local before = state.meter
			if rate > 0 then
				state.meter = math.min(1, state.meter + rate * dt)
				state.seenAt, state.position = self._clock, target:GetPivot().Position
			elseif self._clock - state.seenAt > config.holdTime then
				state.meter = math.max(0, state.meter - dt / config.drainTime)
			end
			if state.meter ~= before then
				call(config.onChanged, target, state.meter)
			end
			if state.meter >= config.suspiciousAt and not state.suspicious then
				state.suspicious = true
				call(config.onSuspicious, target, state.position)
			end
			if state.meter >= 1 and not state.noticed then
				state.noticed = true
				call(config.onNoticed, target, state.position)
			end
			if state.meter <= 0 then
				self._targets[target] = nil
				if state.suspicious or state.noticed then
					call(config.onLost, target, state.position)
				end
			end
		end
	end
	for target in self._targets do
		if not present[target] then
			self._targets[target] = nil -- left the game or died
		end
	end
end

function Senses.start(self: any, getTargets: () -> { Model })
	if self._heartbeat then
		self._heartbeat:Disconnect()
	end
	local interval = 1 / self.config.stepsPerSecond
	local untilNext = math.random() * interval -- so a crowd of NPCs doesn't raycast in the same frame
	local elapsed = 0
	self._heartbeat = RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed >= untilNext then
			local passed = elapsed
			elapsed, untilNext = 0, interval
			self:step(passed, getTargets())
		end
	end)
end

-- How strongly this NPC hears a noise: 1 right next to it, 0 at the edge of its radius or beyond.
function Senses.hearingStrength(self: any, position: Vector3, radius: number, source: Instance?): number
	local ears = eyesOf(self.npc).Position
	local distance = (position - ears).Magnitude
	local reach = radius * self.config.hearing
	if reach <= 0 or distance >= reach then
		return 0
	end
	local ignore: { Instance } = { self.npc }
	if source then
		table.insert(ignore, source)
	end
	reach *= self.config.wallMuffle ^ layersBetween(self, ears, position, ignore, 4)
	return if distance >= reach then 0 else 1 - distance / reach
end

-- Tells every NPC in earshot. radius is how far the noise carries in the open, in studs.
function Senses.makeNoise(position: Vector3, radius: number, source: Instance?)
	for self in active do
		if self.npc ~= source and self.config.onHeard then
			local strength = self:hearingStrength(position, radius, source)
			if strength > 0 then
				call(self.config.onHeard, position, strength, source)
			end
		end
	end
end

-- Forget every target, for example when a round restarts.
function Senses.reset(self: any)
	table.clear(self._targets)
end

function Senses.destroy(self: any)
	active[self] = nil
	if self._heartbeat then
		self._heartbeat:Disconnect()
	end
	self._destroying:Disconnect()
	table.clear(self._targets)
end

return Senses

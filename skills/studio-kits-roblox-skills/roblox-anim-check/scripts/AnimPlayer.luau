--!strict
-- Plays animations through the Animator the safe way, and lists what is playing. Put this ModuleScript
-- where both the code that plays animations and your tests can reach it.
--
--	local AnimPlayer = require(path.AnimPlayer)
--	local player = AnimPlayer.new(character)
--	player:play("rbxassetid://123", { priority = Enum.AnimationPriority.Action, looped = true })
--	player:stop("rbxassetid://123", 0.2)
--	print(AnimPlayer.audit(character).warnings)
--
-- Make one AnimPlayer per character. When the character is replaced (respawn), the old one destroys itself
-- when its Animator leaves the game; create a new one for the new character.

export type PlayOptions = {
	priority: Enum.AnimationPriority?,
	fadeTime: number?,
	weight: number?,
	speed: number?,
	looped: boolean?,
}

export type TrackInfo = {
	name: string,
	id: string,
	priority: string,
	weight: number,
	speed: number,
	looped: boolean,
	isDefault: boolean,
}

export type AuditResult = { tracks: { TrackInfo }, warnings: { string }, playing: number }

export type AuditOptions = { maxTracks: number?, loadedCount: number? }

local AnimPlayer = {}
AnimPlayer.__index = AnimPlayer

-- Higher number wins when two tracks move the same joint. Core is the lowest, and the default Animate script uses it.
local RANK: { [string]: number } = {
	Core = 0,
	Idle = 1,
	Movement = 2,
	Action = 3,
	Action2 = 4,
	Action3 = 5,
	Action4 = 6,
}

-- Names the default Animate script gives its Animation objects.
local DEFAULT_NAMES: { [string]: boolean } = {
	WalkAnim = true,
	RunAnim = true,
	IdleAnim = true,
	Animation1 = true,
	Animation2 = true,
	JumpAnim = true,
	FallAnim = true,
	ClimbAnim = true,
	SitAnim = true,
	ToolNoneAnim = true,
	ToolSlashAnim = true,
	ToolLungeAnim = true,
	WaveAnim = true,
	PointAnim = true,
	DanceAnim = true,
	LaughAnim = true,
	CheerAnim = true,
}

local function nameOf(value: any): string
	if type(value) == "string" then
		return value
	end
	if typeof(value) == "EnumItem" then
		return value.Name
	end
	return tostring(value)
end

-- 123, "123" and "rbxassetid://123" are the same animation.
local function normalize(id: any): string
	if type(id) == "number" then
		return "rbxassetid://" .. string.format("%d", id)
	end
	local text = tostring(id)
	if string.match(text, "^%d+$") then
		return "rbxassetid://" .. text
	end
	return text
end

local function findAnimator(target: any): Animator
	if typeof(target) == "Instance" then
		if target:IsA("Animator") then
			return target
		end
		local humanoid: Instance? = if target:IsA("Humanoid") then target else target:FindFirstChildWhichIsA("Humanoid")
		local holder: Instance? = humanoid or target:FindFirstChildWhichIsA("AnimationController")
		if holder then
			local found = holder:FindFirstChildOfClass("Animator")
			if found then
				return found
			end
			-- Humanoid:LoadAnimation would make one anyway. Making it ourselves keeps it visible and under our control.
			local made = Instance.new("Animator")
			made.Parent = holder
			return made
		end
	end
	error("AnimPlayer.new needs a character, a Humanoid, an AnimationController or an Animator", 3)
end

local function isDefaultTrack(track: any): boolean
	local animation = track.Animation
	if animation then
		if DEFAULT_NAMES[animation.Name] then
			return true
		end
		-- The default Animate script keeps its Animation objects under itself, in StringValues like "walk".
		if typeof(animation) == "Instance" then
			local script = animation:FindFirstAncestor("Animate")
			if script and script:IsA("LuaSourceContainer") then
				return true
			end
		end
	end
	return DEFAULT_NAMES[track.Name] == true
end

function AnimPlayer.new(target: any)
	local animator = findAnimator(target)
	local self = setmetatable({
		animator = animator,
		tracks = {} :: { [string]: AnimationTrack },
		animations = {} :: { [string]: Animation },
		destroyed = false,
		connection = nil :: RBXScriptConnection?,
	}, AnimPlayer)
	-- A respawn removes the old Animator. Clean up so no track or connection is left behind.
	self.connection = animator.AncestryChanged:Connect(function()
		if not animator:IsDescendantOf(game) and not self.destroyed then
			AnimPlayer.destroy(self)
		end
	end)
	return self :: any
end

-- Loads the track once per id and keeps it. Calling play again with the same id reuses it.
function AnimPlayer.play(self: any, animation: any, options: PlayOptions?): AnimationTrack
	assert(not self.destroyed, "AnimPlayer was destroyed. Make a new one for the new character.")
	local opts: PlayOptions = options or {}
	local id = if typeof(animation) == "Instance" then normalize((animation :: Animation).AnimationId) else normalize(animation)
	local track: AnimationTrack? = self.tracks[id]
	if track == nil then
		local object: Animation
		if typeof(animation) == "Instance" then
			object = (animation :: Animation):Clone()
		else
			object = Instance.new("Animation")
			object.AnimationId = id
		end
		self.animations[id] = object
		-- Animator:LoadAnimation is the current way. Humanoid:LoadAnimation is deprecated.
		track = self.animator:LoadAnimation(object)
		self.tracks[id] = track
	end
	local loaded = track :: AnimationTrack
	-- Priority must be set before Play. Changing it on a playing track is allowed, but set it first anyway.
	loaded.Priority = opts.priority or Enum.AnimationPriority.Action
	if opts.looped ~= nil then
		loaded.Looped = opts.looped
	end
	loaded:Play(opts.fadeTime or 0.100000001490116, opts.weight or 1, opts.speed or 1)
	return loaded
end

function AnimPlayer.get(self: any, animation: any): AnimationTrack?
	local id = if typeof(animation) == "Instance" then normalize((animation :: Animation).AnimationId) else normalize(animation)
	return self.tracks[id]
end

function AnimPlayer.stop(self: any, animation: any, fadeTime: number?)
	local track = AnimPlayer.get(self, animation)
	if track then
		track:Stop(fadeTime or 0.100000001490116)
	end
end

function AnimPlayer.stopAll(self: any, fadeTime: number?)
	for _, track in self.tracks do
		track:Stop(fadeTime or 0.100000001490116)
	end
end

-- How many tracks this player has loaded. Compare with the 256 limit.
function AnimPlayer.loadedCount(self: any): number
	local count = 0
	for _ in self.tracks do
		count += 1
	end
	return count
end

function AnimPlayer.destroy(self: any)
	if self.destroyed then
		return
	end
	self.destroyed = true
	if self.connection then
		self.connection:Disconnect()
		self.connection = nil
	end
	for _, track in self.tracks do
		track:Stop(0)
		track:Destroy()
	end
	for _, animation in self.animations do
		animation:Destroy()
	end
	table.clear(self.tracks)
	table.clear(self.animations)
end

-- Checks a list of tracks. Works with plain tables that have the same fields, so you can test it without a rig.
function AnimPlayer.auditTracks(tracks: { any }, options: AuditOptions?): AuditResult
	local opts: AuditOptions = options or {}
	local maxTracks = opts.maxTracks or 50
	local infos: { TrackInfo } = {}
	local warnings: { string } = {}
	local defaultRank = -1
	local defaultName = ""
	for _, track in tracks do
		local priority = nameOf(track.Priority)
		local info: TrackInfo = {
			name = tostring(track.Name),
			id = if track.Animation then tostring(track.Animation.AnimationId) else "",
			priority = priority,
			weight = track.WeightCurrent or 0,
			speed = track.Speed or 1,
			looped = track.Looped == true,
			isDefault = isDefaultTrack(track),
		}
		table.insert(infos, info)
		local rank = RANK[priority] or 0
		if info.isDefault and info.weight > 0 and rank > defaultRank then
			defaultRank = rank
			defaultName = info.name
		end
	end
	for _, info in infos do
		if not info.isDefault and info.weight > 0 and defaultRank >= 0 then
			local rank = RANK[info.priority] or 0
			if rank < defaultRank then
				table.insert(warnings, string.format(
					"%s (%s) has lower priority than the default track %s. The default track wins where they overlap. Use Action or higher.",
					info.name, info.priority, defaultName
				))
			elseif rank == defaultRank then
				table.insert(warnings, string.format(
					"%s (%s) has the same priority as the default track %s. They blend by weight, so it can look mixed. Use Action or higher.",
					info.name, info.priority, defaultName
				))
			end
		end
	end
	local most = math.max(#tracks, opts.loadedCount or 0)
	if most > maxTracks then
		table.insert(warnings, string.format(
			"%d tracks are loaded or playing (limit used here: %d, Roblox warns near 256). Load each animation once and reuse the track.",
			most, maxTracks
		))
	end
	return { tracks = infos, warnings = warnings, playing = #tracks }
end

-- Audits what an Animator is playing now. Pass a character, Humanoid, AnimationController or Animator.
-- It cannot tell who loaded a track, so it cannot find tracks loaded with Humanoid:LoadAnimation.
function AnimPlayer.audit(target: any, options: AuditOptions?): AuditResult
	local animator: Animator? = nil
	local extra: { string } = {}
	if typeof(target) == "Instance" and target:IsA("Animator") then
		animator = target
	else
		local humanoid: Instance? = nil
		if typeof(target) == "Instance" then
			humanoid = if target:IsA("Humanoid") then target else target:FindFirstChildWhichIsA("Humanoid")
		end
		if humanoid then
			animator = humanoid:FindFirstChildOfClass("Animator")
			if animator == nil then
				table.insert(extra, "The Humanoid has no Animator. Humanoid:LoadAnimation (deprecated) would create one for you. Add an Animator on the server, or NPCs can fail to animate.")
			end
		end
	end
	local tracks: { any } = if animator then animator:GetPlayingAnimationTracks() else {}
	local result = AnimPlayer.auditTracks(tracks, options)
	for _, text in extra do
		table.insert(result.warnings, text)
	end
	return result
end

return AnimPlayer

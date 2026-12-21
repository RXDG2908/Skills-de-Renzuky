--!nonstrict
-- Server-side check for hits that a client reports. Put this ModuleScript in ServerScriptService.
-- The client says "I hit X". The server decides if that could be true, using where X was a moment ago.
--
--	local HitCheck = require(game.ServerScriptService.HitCheck)
--	local checker = HitCheck.new({ maxRange = 12, maxAngle = 70, perSecond = 4 })
--	checker:track(player) -- for every player, so the server remembers where they were
--	Guard.listen(remotes.Hit, { Guard.instance("Model", workspace) }, function(player, targetCharacter)
--		local ok, reason = checker:validate(player, targetCharacter)
--		if ok then
--			-- do the damage here, on the server
--		end
--	end)
--
-- Positions are read from the server. Nothing the client sends (except which target) is believed.

export type Options = {
	maxRange: number?, -- studs between the two characters (default 12)
	maxAngle: number?, -- half angle in degrees, the target must be inside this cone in front of the attacker (default 70)
	perSecond: number?, -- hits an attacker may report each second (default 4)
	burst: number?, -- hits allowed at once (default = perSecond)
	rewind: number?, -- longest time to look back, in seconds (default 0.4)
	lagAllowance: number?, -- extra studs added to maxRange for lag (default 2)
	interp: number?, -- seconds the client draws other players in the past (default 0.1)
	timeSlack: number?, -- how much longer than the ping a client time may claim (default 0.15)
	maxSamples: number?, -- samples kept for each character (default 90)
	rayOffset: Vector3?, -- lifts both ends of the wall ray (default 1 stud up)
	wallParams: RaycastParams?, -- extra things the wall ray must ignore. The two characters are always ignored.
	now: (() -> number)?, -- clock in seconds (default os.clock). Use workspace:GetServerTimeNow if clients send times.
	raycast: ((origin: Vector3, direction: Vector3, params: RaycastParams?) -> any)?, -- default workspace:Raycast
	locate: ((character: any) -> (CFrame?, boolean?))?, -- returns the root CFrame and if it is alive
	ping: ((attacker: any) -> number)?, -- round trip in seconds (default Player:GetNetworkPing() * 2)
	heartbeat: any?, -- a signal with :Connect (default RunService.Heartbeat)
	removing: any?, -- a signal that fires the player (default Players.PlayerRemoving)
}

local HitCheck = {}
HitCheck.__index = HitCheck

local function defaultLocate(character: any): (CFrame?, boolean?)
	if typeof(character) ~= "Instance" or not character:IsA("Model") then
		return nil, nil
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return nil, nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	return root.CFrame, humanoid ~= nil and humanoid.Health > 0
end

local function defaultPing(attacker: any): number
	-- A real Player, or a test stand-in that has GetNetworkPing.
	local isPlayer = typeof(attacker) == "Instance" and attacker:IsA("Player")
	local isStandIn = type(attacker) == "table" and type(attacker.GetNetworkPing) == "function"
	if isPlayer or isStandIn then
		return attacker:GetNetworkPing() * 2
	end
	return 0
end

local function defaultRaycast(origin: Vector3, direction: Vector3, params: RaycastParams?)
	return workspace:Raycast(origin, direction, params)
end

-- A ring buffer: the newest sample overwrites the oldest one when it is full.
local function newBuffer(cap: number)
	return { times = table.create(cap), cfs = table.create(cap), head = 0, count = 0, cap = cap }
end

local function push(buffer, at: number, cf: CFrame)
	if buffer.count > 0 and buffer.times[buffer.head] >= at then
		-- Same moment as the newest sample (or an older one): replace it.
		buffer.times[buffer.head] = at
		buffer.cfs[buffer.head] = cf
		return
	end
	buffer.head = buffer.head % buffer.cap + 1
	buffer.times[buffer.head] = at
	buffer.cfs[buffer.head] = cf
	buffer.count = math.min(buffer.count + 1, buffer.cap)
end

-- i = 0 is the newest sample.
local function slot(buffer, i: number): number
	return (buffer.head - 1 - i) % buffer.cap + 1
end

-- Where the character was at time t. Between two samples it blends them. Older than the buffer: the oldest sample.
local function lookup(buffer, t: number): CFrame?
	if buffer.count == 0 then
		return nil
	end
	local newest = slot(buffer, 0)
	if t >= buffer.times[newest] then
		return buffer.cfs[newest]
	end
	for i = 0, buffer.count - 2 do
		local newer, older = slot(buffer, i), slot(buffer, i + 1)
		if t >= buffer.times[older] then
			local span = buffer.times[newer] - buffer.times[older]
			local alpha = if span > 0 then (t - buffer.times[older]) / span else 1
			return buffer.cfs[older]:Lerp(buffer.cfs[newer], alpha)
		end
	end
	return buffer.cfs[slot(buffer, buffer.count - 1)]
end

function HitCheck.new(options: Options?)
	local o: Options = options or {}
	local perSecond = o.perSecond or 4
	local self = setmetatable({
		maxRange = o.maxRange or 12,
		maxAngle = o.maxAngle or 70,
		perSecond = perSecond,
		burst = o.burst or perSecond,
		rewind = o.rewind or 0.4,
		lagAllowance = o.lagAllowance or 2,
		interp = o.interp or 0.1,
		timeSlack = o.timeSlack or 0.15,
		maxSamples = math.max(2, o.maxSamples or 90),
		rayOffset = o.rayOffset or Vector3.new(0, 1, 0),
		wallParams = o.wallParams,
		now = o.now or os.clock,
		raycast = o.raycast,
		locate = o.locate or defaultLocate,
		ping = o.ping or defaultPing,
		heartbeat = o.heartbeat,
		removing = o.removing,
		buffers = setmetatable({}, { __mode = "k" }), -- character -> ring buffer
		buckets = setmetatable({}, { __mode = "k" }), -- attacker -> rate limit state
		tracked = {}, -- player -> true
		connections = {},
	}, HitCheck)
	return self
end

-- Remembers where a character is right now. Call it every Heartbeat, or let :track do it.
-- In tests, pass cf and at to feed positions you made up.
function HitCheck:record(character: any, cf: CFrame?, at: number?): boolean
	if character == nil then
		return false
	end
	local position = cf
	if position == nil then
		position = self.locate(character)
	end
	if position == nil then
		return false
	end
	local buffer = self.buffers[character]
	if not buffer then
		buffer = newBuffer(self.maxSamples)
		self.buffers[character] = buffer
	end
	push(buffer, at or self.now(), position)
	return true
end

-- Where the server remembers this character at time t (nil if it was never recorded).
function HitCheck:positionAt(character: any, t: number): CFrame?
	local buffer = self.buffers[character]
	return buffer and lookup(buffer, t) or nil
end

-- How many samples are stored for this character.
function HitCheck:samples(character: any): number
	local buffer = self.buffers[character]
	return buffer and buffer.count or 0
end

-- Counts what is stored. All three must go back to 0 when players leave.
function HitCheck:size()
	local function count(map)
		local n = 0
		for _ in map do
			n += 1
		end
		return n
	end
	return { buffers = count(self.buffers), buckets = count(self.buckets), tracked = count(self.tracked) }
end

-- Forgets a character or a player, and its rate limit.
function HitCheck:forget(subject: any)
	if subject == nil then
		return
	end
	self.buffers[subject] = nil
	self.buckets[subject] = nil
	self.tracked[subject] = nil
	-- A player also owns the buffer of their current character.
	local ok, character = pcall(function()
		return subject.Character
	end)
	if ok and character ~= nil then
		self.buffers[character] = nil
	end
end

function HitCheck:_connect()
	if #self.connections > 0 then
		return
	end
	local heartbeat = self.heartbeat or game:GetService("RunService").Heartbeat
	local removing = self.removing or game:GetService("Players").PlayerRemoving
	table.insert(
		self.connections,
		heartbeat:Connect(function()
			for player in self.tracked do
				self:record(player.Character)
			end
		end)
	)
	table.insert(
		self.connections,
		removing:Connect(function(player)
			self:forget(player)
		end)
	)
end

-- Samples this player's character on every Heartbeat until they leave (or :forget is called).
function HitCheck:track(player: any)
	self.tracked[player] = true
	self:_connect()
end

function HitCheck:destroy()
	for _, connection in self.connections do
		connection:Disconnect()
	end
	table.clear(self.connections)
	table.clear(self.tracked)
	table.clear(self.buffers)
	table.clear(self.buckets)
end

-- Token bucket: `burst` at once, then `perSecond`.
function HitCheck:_allowed(attacker: any, at: number): boolean
	local bucket = self.buckets[attacker]
	if not bucket then
		bucket = { left = self.burst, at = at }
		self.buckets[attacker] = bucket
	end
	bucket.left = math.min(self.burst, bucket.left + math.max(0, at - bucket.at) * self.perSecond)
	bucket.at = at
	if bucket.left < 1 then
		return false
	end
	bucket.left -= 1
	return true
end

function HitCheck:_wallParams(attackerCharacter: any, targetCharacter: any): RaycastParams?
	local base = self.wallParams
	if self.raycast ~= nil and base == nil then
		return nil
	end
	local params = RaycastParams.new()
	local list = {}
	if base then
		params.FilterType = base.FilterType
		params.CollisionGroup = base.CollisionGroup
		params.RespectCanCollide = base.RespectCanCollide
		params.IgnoreWater = base.IgnoreWater
		for _, item in base.FilterDescendantsInstances do
			table.insert(list, item)
		end
	else
		params.FilterType = Enum.RaycastFilterType.Exclude
	end
	-- Only add the characters to a list that excludes things. An include list never contains them.
	if params.FilterType == Enum.RaycastFilterType.Exclude then
		for _, character in { attackerCharacter, targetCharacter } do
			if typeof(character) == "Instance" then
				table.insert(list, character)
			end
		end
	end
	params.FilterDescendantsInstances = list
	return params
end

-- Returns true, or false and a reason: "not a character", "dead", "too fast", "too far", "behind you", "wall".
-- clientTime is optional: the time the client says it saw the target (same clock as `now`). It can only move
-- the look-back time earlier by ping + timeSlack, and never past `rewind`.
function HitCheck:validate(attacker: any, targetCharacter: any, clientTime: number?): (boolean, string?)
	local attackerCharacter = attacker and attacker.Character
	if attackerCharacter == nil or targetCharacter == nil or attackerCharacter == targetCharacter then
		return false, "not a character"
	end
	local attackerCf, attackerAlive = self.locate(attackerCharacter)
	local targetCf, targetAlive = self.locate(targetCharacter)
	if attackerCf == nil or targetCf == nil then
		return false, "not a character"
	end
	if not attackerAlive or not targetAlive then
		return false, "dead"
	end

	local now = self.now()
	if not self:_allowed(attacker, now) then
		return false, "too fast"
	end

	-- Make sure the newest position is in the buffer, then look back.
	self:record(targetCharacter, targetCf, now)
	local delay = self.ping(attacker) + self.interp
	if type(clientTime) == "number" and clientTime == clientTime then
		delay = math.min(now - clientTime, delay + self.timeSlack)
	end
	delay = math.min(math.max(delay, 0), self.rewind)
	local rewound = self:positionAt(targetCharacter, now - delay) or targetCf

	-- The attacker stays at the server position. Only the target is moved back in time.
	local offset = rewound.Position - attackerCf.Position
	local distance = offset.Magnitude
	if distance > self.maxRange + self.lagAllowance then
		return false, "too far"
	end
	if distance > 0.5 then
		local cosine = math.clamp(attackerCf.LookVector:Dot(offset.Unit), -1, 1)
		if math.deg(math.acos(cosine)) > self.maxAngle then
			return false, "behind you"
		end
	end

	local raycast = self.raycast or defaultRaycast
	local origin = attackerCf.Position + self.rayOffset
	local goal = rewound.Position + self.rayOffset
	local result = raycast(origin, goal - origin, self:_wallParams(attackerCharacter, targetCharacter))
	if result ~= nil then
		local hit = result.Instance
		local ownBody = typeof(hit) == "Instance" and typeof(targetCharacter) == "Instance" and hit:IsDescendantOf(targetCharacter)
		if not ownBody then
			return false, "wall"
		end
	end
	return true, nil
end

return HitCheck

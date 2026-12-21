--!strict
-- Runs rounds: waits for players, counts down, plays, ends properly and starts again.
-- It handles the cases that break most round scripts: players leaving, dying, joining late, and errors in your own code.
--
--	local rounds = Rounds.new({ minPlayers = 2, intermission = 15, length = 180, onStart = function(players) end })
--	rounds:run()

local Players = game:GetService("Players")

export type Result = { reason: string, survivors: { any }, players: { any }, seconds: number }
export type Settings = {
	minPlayers: number?,
	intermission: number?,
	length: number?,
	results: number?,
	endWhenAlive: number?,
	onStart: ((players: { any }) -> ())?,
	onEliminated: ((player: any) -> ())?,
	onEnd: ((result: Result) -> ())?,
	canPlay: ((player: any) -> boolean)?,
	-- For tests, or if your players aren't Player objects.
	getPlayers: (() -> { any })?,
	clock: (() -> number)?,
	state: Instance?,
}

local DEFAULTS = { minPlayers = 2, intermission = 15, length = 180, results = 5, endWhenAlive = 1 }

local Rounds = {}
Rounds.__index = Rounds

function Rounds.new(settings: Settings?)
	local s: any = table.clone(DEFAULTS)
	for key, value in (settings or {}) :: any do
		s[key] = value
	end
	if s.minPlayers < 1 then
		error("minPlayers must be at least 1", 2)
	end
	local self = setmetatable({
		settings = s,
		phase = "Waiting",
		endsAt = 0,
		_alive = {} :: { [any]: boolean },
		_players = {} :: { any },
		_hooks = {} :: { [any]: { RBXScriptConnection } },
		_clock = s.clock or function()
			return workspace:GetServerTimeNow()
		end,
	}, Rounds) :: any
	self:_publish()
	return self
end

-- Puts the phase on an Instance as attributes. Clients can read them, so a countdown needs no RemoteEvent.
function Rounds._publish(self: any)
	local state = self.settings.state
	if state then
		state:SetAttribute("Phase", self.phase)
		state:SetAttribute("EndsAt", self.endsAt)
		state:SetAttribute("Alive", #self:getAlive())
	end
end

function Rounds._enter(self: any, phase: string, seconds: number?)
	self.phase = phase
	self.endsAt = if seconds then self._clock() + seconds else 0
	self:_publish()
end

-- Your callbacks can fail without stopping the rounds.
function Rounds._call(self: any, name: string, ...): boolean
	local callback = self.settings[name]
	if not callback then
		return true
	end
	local ok, err = pcall(callback, ...)
	if not ok then
		warn(string.format("[Rounds] %s failed: %s", name, tostring(err)))
	end
	return ok
end

function Rounds._present(self: any): { any }
	local s, list = self.settings, {}
	for _, player in (if s.getPlayers then s.getPlayers() else Players:GetPlayers()) do
		if not s.canPlay or s.canPlay(player) then
			table.insert(list, player)
		end
	end
	return list
end

function Rounds.getAlive(self: any): { any }
	local list = {}
	for _, player in self._players do
		if self._alive[player] then
			table.insert(list, player)
		end
	end
	return list
end

function Rounds.isAlive(self: any, player: any): boolean
	return self._alive[player] == true
end

-- Takes someone out of the round. Dying and leaving do this by themselves.
function Rounds.eliminate(self: any, player: any)
	if not self._alive[player] then
		return
	end
	self._alive[player] = nil
	self:_unhook(player)
	self:_publish()
	self:_call("onEliminated", player)
end

-- Ends the round now, for example because a team reached its goal.
function Rounds.finish(self: any, reason: string?)
	if self.phase == "Playing" then
		self._finish = reason or "finished"
	end
end

function Rounds._unhook(self: any, player: any)
	for _, connection in self._hooks[player] or {} do
		connection:Disconnect()
	end
	self._hooks[player] = nil
end

-- Out when the character dies, or is removed: falling out of the map doesn't always count as dying.
function Rounds._hook(self: any, player: any)
	if typeof(player) ~= "Instance" or not player:IsA("Player") then
		return
	end
	local list: { RBXScriptConnection } = {}
	self._hooks[player] = list
	local function out()
		self:eliminate(player)
	end
	local function watch(character: Model)
		local humanoid = character:FindFirstChildOfClass("Humanoid") or character:WaitForChild("Humanoid", 10)
		if self._hooks[player] ~= list then
			return
		end
		if humanoid and humanoid:IsA("Humanoid") then
			if humanoid.Health <= 0 then
				out()
			else
				table.insert(list, humanoid.Died:Connect(out))
			end
		end
	end
	table.insert(list, player.CharacterRemoving:Connect(out))
	if player.Character then
		task.spawn(watch, player.Character)
	else
		table.insert(list, player.CharacterAdded:Connect(watch))
	end
end

function Rounds._begin(self: any, players: { any })
	self._players, self._alive, self._finish = players, {}, nil
	for _, player in players do
		self._alive[player] = true
	end
	self:_enter("Starting")
	self._startedAt = self._clock()
	-- onStart may take a while, for example to load a map. The round's clock starts after it.
	if not self:_call("onStart", table.clone(players)) then
		self:_enter("Playing", self.settings.length)
		self:_over("error")
		return
	end
	for _, player in players do
		if self._alive[player] then
			self:_hook(player)
		end
	end
	self._startedAt = self._clock()
	self:_enter("Playing", self.settings.length)
end

function Rounds._over(self: any, reason: string)
	local result = {
		reason = reason,
		survivors = self:getAlive(),
		players = self._players,
		seconds = self._clock() - self._startedAt,
	}
	for _, player in self._players do
		self:_unhook(player)
	end
	self:_enter("Results", self.settings.results)
	self:_call("onEnd", result)
	self._players, self._alive = {}, {}
	self:_publish()
end

-- One look at the clock and the players. run() calls this for you.
function Rounds.step(self: any)
	local s, now, present = self.settings, self._clock(), self:_present()
	if self.phase == "Waiting" then
		if #present >= s.minPlayers then
			self:_enter("Intermission", s.intermission)
		end
	elseif self.phase == "Intermission" then
		if #present < s.minPlayers then
			self:_enter("Waiting")
		elseif now >= self.endsAt then
			self:_begin(present)
		end
	elseif self.phase == "Playing" then
		local here = {}
		for _, player in present do
			here[player] = true
		end
		for _, player in self:getAlive() do
			if not here[player] then
				self:eliminate(player)
			end
		end
		local alive = #self:getAlive()
		-- A round that starts with one player can't end because one is left. That makes testing alone possible.
		local last = math.min(s.endWhenAlive, #self._players - 1)
		if self._finish then
			self:_over(self._finish)
		elseif alive == 0 then
			self:_over("nobody left")
		elseif alive <= last then
			self:_over("last standing")
		elseif now >= self.endsAt then
			self:_over("time")
		end
	elseif self.phase == "Results" and now >= self.endsAt then
		if #present >= s.minPlayers then
			self:_enter("Intermission", s.intermission)
		else
			self:_enter("Waiting")
		end
	end
end

-- Starts the rounds in the background and keeps them going until stop.
function Rounds.run(self: any)
	if self._running then
		return
	end
	local token = {}
	self._running = token
	task.spawn(function()
		while self._running == token do
			local ok, err = pcall(self.step, self)
			if not ok then
				warn("[Rounds] " .. tostring(err))
			end
			task.wait(0.1)
		end
	end)
end

function Rounds.stop(self: any)
	self._running = nil
	for _, player in self._players do
		self:_unhook(player)
	end
	self._players, self._alive = {}, {}
	self:_enter("Waiting")
end

return Rounds

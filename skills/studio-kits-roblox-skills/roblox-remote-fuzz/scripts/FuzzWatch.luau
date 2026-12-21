--!nonstrict
-- The server half of RemoteFuzz. It listens for the fuzzing client, and while the test runs it records
-- server errors (LogService) and compares each player's leaderstats and attributes before and after
-- every group of hostile calls. At the end it prints a report like:
--
--	Remote ReplicatedStorage.Buy
--	  - error at ServerScriptService.Shop line 12 with NaN: attempt to compare number with nil
--	  - leaderstats.Cash changed 100 -> -1000000000 (Alice) with -1e9
--
-- Put this ModuleScript in ServerScriptService and start it from a Script in a TEST place:
--
--	local FuzzWatch = require(script.Parent.FuzzWatch)
--	FuzzWatch.start({
--		beforeGroup = function(player) player.leaderstats.Cash.Value = 100 end, -- optional: reset state
--		extra = function(player) return { Level = player:GetAttribute("Level") } end, -- optional: more values to watch
--	})
--
-- It refuses to run outside Roblox Studio. Remove it before you publish.

local FuzzWatch = {}
FuzzWatch.CONTROL_NAME = "FuzzWatchControl"

-- Text for a value, short and readable. Whole numbers are written out, NaN and infinity by name.
function FuzzWatch.formatValue(value)
	if type(value) == "number" then
		if value ~= value then
			return "NaN"
		elseif value == math.huge then
			return "inf"
		elseif value == -math.huge then
			return "-inf"
		end
		local text = string.format("%.15g", value)
		text = string.gsub(text, "e%+", "e")
		text = string.gsub(text, "e(%-?)0+(%d)", "e%1%2")
		return text
	elseif type(value) == "string" then
		return '"' .. string.sub(value, 1, 30) .. (#value > 30 and '..."' or '"')
	end
	return tostring(value)
end

-- The numbers, strings and booleans that matter for one player.
-- It reads leaderstats, attributes and the number of tools in the Backpack. `extra(player)` may add more.
function FuzzWatch.snapshotPlayer(player, extra)
	local values = {}
	local stats = player:FindFirstChild("leaderstats")
	if stats then
		for _, child in stats:GetChildren() do
			if child:IsA("ValueBase") then
				local value = child.Value
				if type(value) == "number" or type(value) == "string" or type(value) == "boolean" then
					values["leaderstats." .. child.Name] = value
				end
			end
		end
	end
	for name, value in player:GetAttributes() do
		if type(value) == "number" or type(value) == "string" or type(value) == "boolean" then
			values["attribute." .. name] = value
		end
	end
	local backpack = player:FindFirstChildOfClass("Backpack")
	if backpack then
		values["Backpack tools"] = #backpack:GetChildren()
	end
	if extra then
		local ok, more = pcall(extra, player)
		if ok and type(more) == "table" then
			for key, value in more do
				values[tostring(key)] = value
			end
		end
	end
	return values
end

-- { [player name] = values } for a list of players.
function FuzzWatch.snapshot(players, extra)
	local all = {}
	for _, player in players do
		all[player.Name] = FuzzWatch.snapshotPlayer(player, extra)
	end
	return all
end

local function sameValue(a, b)
	return a == b or (a ~= a and b ~= b) -- two NaN count as the same
end

local function sortedKeys(...)
	local set, list = {}, {}
	for _, dictionary in { ... } do
		for key in dictionary do
			if not set[key] then
				set[key] = true
				table.insert(list, key)
			end
		end
	end
	table.sort(list)
	return list
end

-- What changed between two snapshots, for players present in both:
-- a list of { player, key, before, after }, sorted by player and key.
function FuzzWatch.diff(before, after)
	local changes = {}
	for _, name in sortedKeys(before or {}, after or {}) do
		local old, new = before and before[name], after and after[name]
		if old and new then
			for _, key in sortedKeys(old, new) do
				if not sameValue(old[key], new[key]) then
					table.insert(changes, { player = name, key = key, before = old[key], after = new[key] })
				end
			end
		end
	end
	return changes
end

-- "ServerScriptService.Shop:12: attempt to ..." becomes { where, line, text }. Other messages give { text }.
function FuzzWatch.parseError(message)
	local first = string.match(message, "^[^\n]*") or message
	local where, line, text = string.match(first, "^%s*([%w_%.%-%s]-):(%d+):%s*(.*)$")
	if where and where ~= "" and #where < 120 then
		return { where = where, line = tonumber(line), text = text }
	end
	return { text = first }
end

-- One test run. It is plain data, so it can be tested without Studio. Feed it events:
-- begin(snapshot), mark({ remote, label, kind }, snapshot), log(message), finish(snapshot).
local Run = {}
Run.__index = Run

function FuzzWatch.newRun()
	return setmetatable({ groups = {}, current = nil, startSnapshot = {} }, Run)
end

function Run:begin(snapshot)
	self.startSnapshot = snapshot
end

function Run:_close(snapshot)
	if self.current then
		self.current.changes = FuzzWatch.diff(self.startSnapshot, snapshot)
		table.insert(self.groups, self.current)
		self.current = nil
	end
end

-- A new group of calls starts. `snapshot` is the state now, which ends the group before.
function Run:mark(info, snapshot)
	self:_close(snapshot)
	self.current = { remote = info.remote, label = info.label, kind = info.kind or "hostile", errors = {}, changes = {} }
	self.startSnapshot = snapshot
end

-- Use after your own reset, so the reset does not look like a change.
function Run:rebase(snapshot)
	self.startSnapshot = snapshot
end

function Run:log(message)
	if not self.current then
		return
	end
	local parsed = FuzzWatch.parseError(message)
	for _, known in self.current.errors do
		if known.where == parsed.where and known.line == parsed.line and known.text == parsed.text then
			known.count += 1
			return
		end
	end
	table.insert(self.current.errors, { where = parsed.where, line = parsed.line, text = parsed.text, count = 1 })
end

function Run:finish(snapshot)
	self:_close(snapshot)
end

function Run:report()
	return { groups = self.groups }
end

local MAX_PER_REMOTE = 8

-- Plain text for a report from Run:report().
-- PROBLEMS = errors and changed values after hostile calls. CHECK BY HAND = changes after valid calls or a burst.
function FuzzWatch.formatReport(report)
	local order, byRemote = {}, {}
	local function entryFor(name)
		if not byRemote[name] then
			byRemote[name] = { name = name, problems = {}, hand = {}, seen = {} }
			table.insert(order, name)
		end
		return byRemote[name]
	end
	local function add(entry, list, text)
		if not entry.seen[text] then
			entry.seen[text] = true
			table.insert(list, text)
		end
	end

	for _, group in report.groups do
		local entry = entryFor(group.remote)
		local label = group.label
		for _, err in group.errors do
			local where = err.where and string.format("%s line %d", err.where, err.line) or "the server log"
			if group.kind == "valid" then
				add(entry, entry.problems, string.format("the sample call itself raised an error at %s: %s", where, err.text))
			else
				add(entry, entry.problems, string.format("error at %s with %s: %s", where, label, err.text))
			end
		end
		for _, change in group.changes do
			local text = string.format("%s changed %s -> %s (%s)", change.key, FuzzWatch.formatValue(change.before), FuzzWatch.formatValue(change.after), change.player)
			if group.kind == "valid" or group.kind == "burst" then
				add(entry, entry.hand, string.format("after %s, %s", label, text))
			else
				add(entry, entry.problems, string.format("%s with %s", text, label))
			end
		end
	end

	local problemRemotes, handRemotes, clean = 0, 0, {}
	for _, name in order do
		local entry = byRemote[name]
		if #entry.problems > 0 then
			problemRemotes += 1
		elseif #entry.hand > 0 then
			handRemotes += 1
		else
			table.insert(clean, name)
		end
	end

	local lines = {
		string.format("RemoteFuzz server report: %d remotes tested, %d with problems, %d to check by hand.", #order, problemRemotes, handRemotes),
	}
	local function section(title, key)
		local started = false
		for _, name in order do
			local list = byRemote[name][key]
			if #list > 0 then
				if not started then
					table.insert(lines, title)
					started = true
				end
				table.insert(lines, "Remote " .. name)
				for i, text in list do
					if i > MAX_PER_REMOTE then
						table.insert(lines, string.format("  ... and %d more", #list - MAX_PER_REMOTE))
						break
					end
					table.insert(lines, "  - " .. text)
				end
			end
		end
	end
	section("PROBLEMS (hostile calls caused these)", "problems")
	section("CHECK BY HAND (after valid calls or a burst, may be fine)", "hand")
	if #clean > 0 then
		table.insert(lines, "NO FINDINGS: " .. table.concat(clean, ", "))
	end
	return table.concat(lines, "\n")
end

-- Starts listening. Returns { stop = function }.
-- options.beforeGroup(player) runs before each group, to put your test state back (cash, items).
-- options.extra(player) returns a table of extra values to watch.
function FuzzWatch.start(options)
	options = options or {}
	local RunService = game:GetService("RunService")
	if not RunService:IsStudio() then
		error("FuzzWatch only runs in Roblox Studio. Remove it from live servers.", 2)
	end
	local Players = game:GetService("Players")
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local LogService = game:GetService("LogService")

	local control = Instance.new("RemoteEvent")
	control.Name = FuzzWatch.CONTROL_NAME
	control.Parent = ReplicatedStorage

	local run, fuzzer
	local function snap()
		return FuzzWatch.snapshot(Players:GetPlayers(), options.extra)
	end
	local function reset()
		if options.beforeGroup then
			for _, player in Players:GetPlayers() do
				local ok, err = pcall(options.beforeGroup, player)
				if not ok then
					warn("FuzzWatch: beforeGroup failed: " .. tostring(err))
				end
			end
		end
	end

	local logConnection = LogService.MessageOut:Connect(function(message, messageType)
		if run and messageType == Enum.MessageType.MessageError then
			run:log(message)
		end
	end)

	local connection = control.OnServerEvent:Connect(function(player, action, a, b, c)
		if type(action) ~= "string" then
			return
		end
		local ok, err = pcall(function()
			if action == "begin" then
				fuzzer, run = player, FuzzWatch.newRun()
				reset()
				run:begin(snap())
			elseif player == fuzzer and run then
				if action == "mark" then
					if type(a) ~= "string" or type(b) ~= "string" then
						return
					end
					run:mark({ remote = string.sub(a, 1, 200), label = string.sub(b, 1, 100), kind = type(c) == "string" and c or "hostile" }, snap())
					reset()
					run:rebase(snap())
				elseif action == "end" then
					run:finish(snap())
					local text = FuzzWatch.formatReport(run:report())
					run = nil
					print(text)
					control:FireClient(player, "report", text)
				end
			end
		end)
		if not ok then
			warn("FuzzWatch: " .. tostring(err))
		end
	end)

	return {
		stop = function()
			connection:Disconnect()
			logConnection:Disconnect()
			control:Destroy()
		end,
	}
end

return FuzzWatch

--!nonstrict
-- Attacks your own RemoteEvents and RemoteFunctions from a client during a Studio play test.
-- It fires hostile values (NaN, infinity, huge and negative numbers, 100,000 character strings,
-- broken text, deep tables, other players' instances, extra arguments, a burst of 200 calls) and
-- reports what the server did. Pair it with FuzzWatch on the server, which sees errors and changed values.
--
-- On the client (a LocalScript in StarterPlayerScripts, or the command bar while the client runs):
--
--	local Fuzz = require(game.ReplicatedStorage.RemoteFuzz)
--	Fuzz.run({
--		ignore = { "Chat" },                                 -- names or paths to skip
--		samples = { Buy = { { "Sword", 1 } } },              -- a call that works, per remote (best results)
--	})
--
-- It only runs in Studio. Use a test place: it will break things on purpose.

local Fuzz = {}
Fuzz.CONTROL_NAME = "FuzzWatchControl"
Fuzz.DEFAULT_IGNORE = { "FuzzWatchControl", "DefaultChatSystemChatEvents" }
Fuzz.CATEGORIES = {
	"nil", "nan", "inf", "huge", "negative", "zero", "fraction", "emptyString", "longString", "invalidUtf8",
	"oddString", "wrongType", "deepTable", "wideTable", "oddKeys", "instance", "clientOnlyInstance", "robloxType", "random",
}

-- Short, readable text for any value. Used in reports and tests.
function Fuzz.describe(value)
	local kind = typeof(value)
	if kind == "number" then
		if value ~= value then
			return "NaN"
		elseif value == math.huge then
			return "inf"
		elseif value == -math.huge then
			return "-inf"
		end
		return tostring(value)
	elseif kind == "string" then
		local preview = string.gsub(string.sub(value, 1, 16), "[^%w%p ]", function(char)
			return string.format("\\%d", string.byte(char))
		end)
		local text = string.format('string of %d bytes "%s%s"', #value, preview, #value > 16 and "..." or "")
		if utf8.len(value) == nil then
			text ..= " (not valid UTF-8)"
		end
		return text
	elseif kind == "table" then
		local entries = 0
		for _ in value do
			entries += 1
		end
		local function depthOf(node, seen, depth)
			if depth > 300 or seen[node] then
				return depth
			end
			seen[node] = true
			local deepest = depth
			for _, child in node do
				if type(child) == "table" then
					deepest = math.max(deepest, depthOf(child, seen, depth + 1))
				end
			end
			seen[node] = nil
			return deepest
		end
		return string.format("table of %d entries, %d deep", entries, depthOf(value, {}, 1))
	elseif kind == "Instance" then
		return string.format("Instance %s '%s'", value.ClassName, value.Name)
	elseif kind == "buffer" then
		return string.format("buffer of %d bytes", buffer.len(value)) -- tostring gives a memory address that changes every run
	end
	return kind .. " " .. tostring(value)
end

-- Instances worth sending: the workspace, the player, another player's character.
function Fuzz.defaultInstances()
	local list = { { label = "workspace", value = workspace } }
	if workspace:FindFirstChild("Terrain") then
		table.insert(list, { label = "Terrain", value = workspace.Terrain })
	end
	local Players = game:GetService("Players")
	local me = Players.LocalPlayer
	if me then
		table.insert(list, { label = "the local player", value = me })
		if me.Character then
			table.insert(list, { label = "own character", value = me.Character })
		end
		for _, other in Players:GetPlayers() do
			if other ~= me then
				table.insert(list, { label = "another player", value = other })
				if other.Character then
					table.insert(list, { label = "another player's character", value = other.Character })
				end
				break
			end
		end
	end
	return list
end

-- The hostile values: a list of { category, label, value }. The same seed gives the same list.
-- context.instances = { { label, value } } replaces the default instances.
function Fuzz.values(seed, context)
	context = context or {}
	local rng = Random.new(seed or 1)
	local list = {}
	local function add(category, label, value)
		table.insert(list, { category = category, label = label, value = value })
	end

	add("nil", "nil", nil)
	add("nan", "NaN", 0 / 0)
	add("inf", "inf", math.huge)
	add("inf", "-inf", -math.huge)
	add("huge", "1e308", 1e308)
	add("huge", "2^53", 2 ^ 53)
	add("huge", "2^63", 2 ^ 63)
	add("huge", "-1e308", -1e308)
	add("negative", "-1", -1)
	add("negative", "-1e9", -1e9)
	add("negative", "-2^31", -(2 ^ 31))
	add("zero", "0", 0)
	add("zero", "-0", -0)
	add("fraction", "0.5", 0.5)
	add("fraction", "1e-300", 1e-300)
	add("fraction", "1/3", 1 / 3)

	add("emptyString", "empty string", "")
	add("longString", "100000 characters", string.rep("A", 100000))
	add("invalidUtf8", "bytes 255 254", "\255\254\253")
	add("invalidUtf8", "overlong 192 128", "\192\128")
	add("invalidUtf8", "surrogate", "\237\160\128")
	add("invalidUtf8", "cut sequence", "\240\40\140\40")
	add("oddString", "null byte", "a\0b")
	add("oddString", "format codes", "%s%d%n{0}${x}")
	add("oddString", "line breaks", "a\r\nb\tc")
	add("oddString", "right-to-left mark", "abc\u{202E}def")
	add("oddString", "quote and sql", "'; DROP TABLE users; --")
	add("oddString", "path", "../../..//etc")
	add("oddString", "rich text", '<font size="99999">x</font>')

	add("wrongType", "true", true)
	add("wrongType", "false", false)
	add("wrongType", "number as text", "1")
	add("wrongType", "NaN as text", "NaN")
	add("wrongType", "empty table", {})
	add("wrongType", "array table", { 1, 2, 3 })
	add("wrongType", "dictionary table", { a = 1 })

	local deep = {}
	local node = deep
	for _ = 1, 100 do
		local child = {}
		node.next = child
		node = child
	end
	add("deepTable", "table 100 deep", deep)
	local wide = {}
	for i = 1, 5000 do
		wide[i] = i
	end
	add("wideTable", "array of 5000", wide)
	local wideDictionary = {}
	for i = 1, 500 do
		wideDictionary["key" .. i] = i
	end
	add("wideTable", "500 string keys", wideDictionary)

	local shared = { 1 }
	add("oddKeys", "same table twice", { shared, shared })
	add("oddKeys", "odd number keys", { [-1] = 1, [0] = 2, [1.5] = 3, [2 ^ 53] = 4 })
	add("oddKeys", "sparse array", { [1] = "a", [3] = "c", [100] = "x" })
	add("oddKeys", "names like internals", { __index = {}, self = "self", parent = "parent", [""] = "empty key" })
	local loop = {}
	loop.me = loop
	add("oddKeys", "table that contains itself", loop)

	for _, item in context.instances or Fuzz.defaultInstances() do
		add("instance", item.label, item.value)
	end
	local lonely = Instance.new("Part")
	add("clientOnlyInstance", "a part only the client has", lonely)

	add("robloxType", "Vector3 NaN", Vector3.new(0 / 0, 0 / 0, 0 / 0))
	add("robloxType", "Vector3 inf", Vector3.new(math.huge, -math.huge, 1e38))
	add("robloxType", "CFrame NaN", CFrame.new(0 / 0, 0, 0))
	add("robloxType", "Color3 out of range", Color3.new(2, -1, 0 / 0))
	add("robloxType", "UDim2 NaN", UDim2.new(0 / 0, 0, 0, 0))
	add("robloxType", "an Enum item", Enum.Material.Plastic)
	if buffer then
		add("robloxType", "a buffer", buffer.create(16))
	end

	add("random", "random huge number", rng:NextNumber() * 1e300)
	add("random", "random integer", rng:NextInteger(-2147483648, 2147483647))
	local bytes = {}
	for i = 1, 64 do
		bytes[i] = string.char(rng:NextInteger(0, 255))
	end
	add("random", "64 random bytes", table.concat(bytes))
	return list
end

-- Turns the values into calls. Returns a list of groups:
-- { label, category, kind = "valid" | "hostile" | "extra" | "burst", burst = bool, calls = { packedArgs, ... } }.
-- options.samples = list of argument lists that work, e.g. { { "Sword", 1 } }. With samples, each hostile
-- value replaces one argument at a time, which reaches the code behind the type checks.
-- Without samples the value goes at every position in front of 1 or "x" fillers.
function Fuzz.groups(values, options)
	options = options or {}
	local samples = options.samples
	local hasSamples = samples ~= nil and #samples > 0
	local maxArgs = options.maxArgs or 3
	local burstCount = options.burst or 200
	local groups = {}

	local function copyOf(sample)
		local n = sample.n or #sample
		local args = table.pack(table.unpack(sample, 1, n))
		args.n = n
		return args
	end

	if hasSamples then
		local calls = {}
		for _, sample in samples do
			table.insert(calls, copyOf(sample))
		end
		table.insert(groups, { label = "valid sample call", category = "valid", kind = "valid", calls = calls })
	end

	for _, entry in values do
		local calls = {}
		local value = entry.value
		if hasSamples then
			for _, sample in samples do
				local n = sample.n or #sample
				for position = 1, n do
					local args = copyOf(sample)
					args[position] = value
					table.insert(calls, args)
				end
				local more = copyOf(sample)
				more[n + 1] = value
				more.n = n + 1
				table.insert(calls, more)
			end
		else
			for position = 1, maxArgs do
				for _, filler in position == 1 and { false } or { 1, "x" } do
					local args = { n = position }
					for i = 1, position - 1 do
						args[i] = filler
					end
					args[position] = value
					table.insert(calls, args)
				end
			end
		end
		table.insert(groups, { label = entry.label, category = entry.category, kind = "hostile", calls = calls })
	end

	local extra = { table.pack(), table.pack(1, 2, 3, 4, 5, 6, 7, 8), table.pack("x", "x", "x", "x", "x", "x", "x", "x"), table.pack(nil, nil, nil, nil, nil) }
	if hasSamples then
		for _, sample in samples do
			local args = copyOf(sample)
			for i = 1, 5 do
				args[args.n + i] = i
			end
			args.n += 5
			table.insert(extra, args)
		end
	end
	table.insert(groups, { label = "extra or missing arguments", category = "extra", kind = "extra", calls = extra })

	local template = {}
	if hasSamples then
		table.insert(template, copyOf(samples[1]))
	else
		template = { table.pack(1), table.pack("x"), table.pack() }
	end
	local burst = {}
	for i = 1, burstCount do
		table.insert(burst, template[(i - 1) % #template + 1])
	end
	table.insert(groups, { label = string.format("burst of %d calls", burstCount), category = "burst", kind = "burst", burst = true, calls = burst })
	return groups
end

-- Keeps the test from flooding Studio. take() waits until a call is allowed. spend(n) charges n calls
-- that were sent without waiting (a burst), so later calls wait until the debt is paid.
local RateLimiter = {}
RateLimiter.__index = RateLimiter
Fuzz.RateLimiter = RateLimiter

-- perSecond: steady speed. clock(): seconds. wait(seconds): how to wait. capacity: calls allowed at once.
function RateLimiter.new(perSecond, clock, wait, capacity)
	capacity = capacity or perSecond
	return setmetatable({ rate = perSecond, clock = clock, wait = wait, capacity = capacity, tokens = capacity, last = clock() }, RateLimiter)
end

function RateLimiter:_refill()
	local now = self.clock()
	self.tokens = math.min(self.capacity, self.tokens + (now - self.last) * self.rate)
	self.last = now
end

function RateLimiter:take()
	self:_refill()
	while self.tokens < 1 - 1e-9 do
		self.wait((1 - self.tokens) / self.rate)
		self:_refill()
	end
	self.tokens -= 1
end

function RateLimiter:spend(count)
	self:_refill()
	self.tokens -= count
end

-- Waits until isDone() is true or `timeout` seconds pass. Returns whether it finished.
function Fuzz.waitFor(isDone, timeout, clock, wait, step)
	local start = clock()
	while not isDone() do
		if clock() - start >= timeout then
			return false
		end
		wait(step or 0.05)
	end
	return true
end

-- Ignore list: "Name", "Folder.Remote" (a path), "Name*" (starts with), or the name of a folder
-- (everything inside it is skipped).
function Fuzz.isIgnored(fullName, ignore)
	local segments = string.split(fullName, ".")
	local name = segments[#segments]
	for _, item in ignore or {} do
		if string.sub(item, -1) == "*" then
			local prefix = string.sub(item, 1, -2)
			if string.sub(fullName, 1, #prefix) == prefix then
				return true
			end
			for _, segment in segments do
				if string.sub(segment, 1, #prefix) == prefix then
					return true
				end
			end
		elseif fullName == item or name == item or string.sub(fullName, 1, #item + 1) == item .. "." then
			return true
		elseif not string.find(item, ".", 1, true) and table.find(segments, item) then
			return true
		end
	end
	return false
end

-- Every RemoteEvent, UnreliableRemoteEvent and RemoteFunction under the roots, except ignored ones.
-- Returns a list of { remote, name } sorted by name.
function Fuzz.findRemotes(roots, ignore)
	local found, seen = {}, {}
	local function consider(instance)
		if seen[instance] then
			return
		end
		if instance:IsA("RemoteEvent") or instance:IsA("RemoteFunction") or instance:IsA("UnreliableRemoteEvent") then
			seen[instance] = true
			local name = instance:GetFullName()
			if not Fuzz.isIgnored(name, ignore) then
				table.insert(found, { remote = instance, name = name })
			end
		end
	end
	for _, root in roots do
		consider(root)
		for _, descendant in root:GetDescendants() do
			consider(descendant)
		end
	end
	table.sort(found, function(a, b)
		return a.name < b.name
	end)
	return found
end

local function fire(remote, args, timeout, result, clock, wait)
	result.sent += 1
	if remote:IsA("RemoteFunction") then
		local done, ok, message = false, nil, nil
		local thread = task.spawn(function()
			ok, message = pcall(function()
				return remote:InvokeServer(table.unpack(args, 1, args.n))
			end)
			done = true
		end)
		if not Fuzz.waitFor(function()
			return done
		end, timeout, clock, wait) then
			result.timeouts += 1
			pcall(task.cancel, thread)
			return
		end
		if not ok then
			result.failed += 1
			result.firstFailure = result.firstFailure or tostring(message)
		end
	else
		local ok, message = pcall(function()
			remote:FireServer(table.unpack(args, 1, args.n))
		end)
		if not ok then
			result.failed += 1
			result.firstFailure = result.firstFailure or tostring(message)
		end
	end
end

-- What the client saw, one line per remote.
function Fuzz.formatClient(results)
	local lines = {}
	for _, result in results do
		local line = string.format("%s: sent %d", result.name, result.sent)
		if result.failed > 0 then
			line ..= string.format(", %d failed (first: %s)", result.failed, string.sub(result.firstFailure or "", 1, 120))
		end
		if result.timeouts > 0 then
			line ..= string.format(", %d got NO ANSWER within the timeout (the server handler may be stuck)", result.timeouts)
		end
		table.insert(lines, line)
	end
	return table.concat(lines, "\n")
end

-- Runs the whole test. Options (all optional):
--	roots {Instance}      where to look for remotes. Default: ReplicatedStorage
--	ignore {string}       remotes or folders to skip, see Fuzz.isIgnored
--	samples {name = {args}}  working calls, by remote name or full path
--	seed number           same seed, same values
--	perSecond number      steady speed, default 60 calls per second
--	timeout number        seconds to wait for a RemoteFunction answer, default 3
--	burst number          size of the burst, default 200
--	settle number         seconds to wait after each group so server errors arrive, default 0.15
--	maxArgs number        argument positions tried when there is no sample, default 3
function Fuzz.run(options)
	options = options or {}
	local RunService = game:GetService("RunService")
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	if not RunService:IsStudio() then
		error("RemoteFuzz only runs in Roblox Studio, in a test place.", 2)
	end
	if not RunService:IsClient() then
		error("RemoteFuzz must run on a client. Press Play (not Run) and use a LocalScript or the client command bar.", 2)
	end
	local ignore = {}
	for _, item in Fuzz.DEFAULT_IGNORE do
		table.insert(ignore, item)
	end
	for _, item in options.ignore or {} do
		table.insert(ignore, item)
	end
	local remotes = Fuzz.findRemotes(options.roots or { ReplicatedStorage }, ignore)
	local clock, wait = options.clock or os.clock, options.wait or task.wait
	local limiter = RateLimiter.new(options.perSecond or 60, clock, wait, 20)
	local timeout, settle = options.timeout or 3, options.settle or 0.15
	local values = Fuzz.values(options.seed or 1, { instances = options.instances })

	local control = ReplicatedStorage:WaitForChild(Fuzz.CONTROL_NAME, 2)
	local serverReport
	if control then
		control.OnClientEvent:Connect(function(kind, text)
			if kind == "report" then
				serverReport = text
			end
		end)
		control:FireServer("begin")
		wait(0.3)
	else
		warn("FuzzWatch is not running on the server. You will only get client-side results, no errors or changed values.")
	end

	local results = {}
	for _, found in remotes do
		local remote, name = found.remote, found.name
		local samples = options.samples and (options.samples[name] or options.samples[remote.Name])
		local result = { name = name, sent = 0, failed = 0, timeouts = 0 }
		table.insert(results, result)
		for _, group in Fuzz.groups(values, { samples = samples, maxArgs = options.maxArgs, burst = options.burst }) do
			if control then
				control:FireServer("mark", name, group.label, group.kind)
			end
			for _, args in group.calls do
				if not group.burst then
					limiter:take()
				end
				fire(remote, args, timeout, result, clock, wait)
			end
			if group.burst then
				limiter:spend(#group.calls)
			end
			wait(settle)
		end
	end

	if control then
		control:FireServer("end")
		Fuzz.waitFor(function()
			return serverReport ~= nil
		end, 5, clock, wait)
	end
	local text = string.format("RemoteFuzz: %d remotes tested\n%s", #results, Fuzz.formatClient(results))
	print(text)
	if serverReport then
		print(serverReport)
	end
	return { results = results, serverReport = serverReport, text = text }
end

return Fuzz

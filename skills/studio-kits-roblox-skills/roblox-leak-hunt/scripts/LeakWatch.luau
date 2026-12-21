--!strict
-- Repeats something, such as a respawn, and reports what piles up each time.
--
--	print(LeakWatch.report(LeakWatch.run(function() player:LoadCharacterAsync() end)))

export type Options = { rounds: number?, settle: number?, roots: { Instance }? }
export type Result = { rounds: number, growing: { { what: string, perRound: number } }, memoryPerRound: number }

local LeakWatch = {}

-- Counts instances by class and name.
function LeakWatch.count(roots: { Instance }): { [string]: number }
	local counts = {}
	for _, root in roots do
		for _, inst in root:GetDescendants() do
			local key = inst.ClassName .. " " .. inst.Name
			counts[key] = (counts[key] or 0) + 1
		end
	end
	return counts
end

-- Only something that grows in every round is reported. The first round is a warm-up, because caches fill up then.
function LeakWatch.run(action: (round: number) -> (), options: Options?): Result
	local o: Options = options or {}
	local rounds = math.max(o.rounds or 5, 2)
	local settle = o.settle or 1
	local roots = o.roots
		or { workspace, game:GetService("Players"), game:GetService("ReplicatedStorage"), game:GetService("Lighting"), game:GetService("SoundService") }

	action(0)
	task.wait(settle)
	local first = LeakWatch.count(roots)
	local last = first
	local lowest: { [string]: number } = {}
	local memory = gcinfo()
	for round = 1, rounds do
		action(round)
		task.wait(settle)
		local now = LeakWatch.count(roots)
		for key, count in now do
			local growth = count - (last[key] or 0)
			lowest[key] = if round == 1 then growth else math.min(lowest[key] or 0, growth)
		end
		for key in lowest do
			if not now[key] then
				lowest[key] = 0
			end
		end
		last = now
	end

	local growing = {}
	for key, growth in lowest do
		if growth > 0 then
			table.insert(growing, { what = key, perRound = (last[key] - (first[key] or 0)) / rounds })
		end
	end
	table.sort(growing, function(a, b)
		return if a.perRound == b.perRound then a.what < b.what else a.perRound > b.perRound
	end)
	return { rounds = rounds, growing = growing, memoryPerRound = (gcinfo() - memory) / rounds }
end

function LeakWatch.report(result: Result): string
	local lines = {}
	for _, entry in result.growing do
		table.insert(lines, string.format("  +%.1f each time  %s", entry.perRound, entry.what))
	end
	if #lines == 0 then
		table.insert(lines, "  no instances pile up")
	end
	table.insert(lines, 1, string.format("After %d repeats:", result.rounds))
	table.insert(lines, string.format("  script memory changed by %.0f KB each time", result.memoryPerRound))
	return table.concat(lines, "\n")
end

return LeakWatch

--!strict
-- LootBudget: decides which loot spawns where, and tells you what a run is worth before players do.
--
--   local result = LootBudget.roll(spec)                     -- for the game: result.picks
--   print(LootBudget.report(LootBudget.simulate(spec, 2000)))  -- for you: average, range, odds per item
--
-- It only decides. You spawn the models, so it fits any game.

local LootBudget = {}

export type Item = { id: string, value: number?, weight: number? }
export type Spot = {
	id: string,
	room: string?,
	items: { string }, -- item ids that fit here; one is picked by weight
	always: boolean?, -- filled on every run, before anything else
	slot: string?, -- spots with the same slot share one space, so only one of them is filled
}
export type Spec = {
	items: { Item },
	spots: { Spot },
	roomLimits: { [string]: number }?, -- most items per room (default: no limit)
	min: number?, -- how many items per run
	max: number?,
	allowRepeats: boolean?, -- let one room hold two of the same item
}
export type Pick = { spot: string, room: string, item: string, value: number }
export type Result = { picks: { Pick }, value: number }
export type Stats = {
	runs: number,
	average: number, median: number, low: number, high: number, lowest: number, highest: number,
	averageCount: number,
	items: { [string]: { chance: number, perRun: number } },
	rooms: { [string]: number },
}

local NO_ROOM = "(no room)"

-- Every mistake in a spec, as readable text. An empty list means it is fine.
function LootBudget.validate(spec: Spec): { string }
	local problems, items, spots = {}, {}, {}
	for _, item in spec.items do
		if items[item.id] then
			table.insert(problems, string.format("item %q is listed twice", item.id))
		end
		items[item.id] = true
		if (item.weight or 1) < 0 then
			table.insert(problems, string.format("item %q has a negative weight", item.id))
		end
	end
	for _, spot in spec.spots do
		if spots[spot.id] then
			table.insert(problems, string.format("spot %q is listed twice", spot.id))
		end
		spots[spot.id] = true
		if #spot.items == 0 then
			table.insert(problems, string.format("spot %q has no items", spot.id))
		end
		for _, id in spot.items do
			if not items[id] then
				table.insert(problems, string.format("spot %q uses item %q, which does not exist", spot.id, id))
			end
		end
	end
	if spec.min and spec.max and spec.min > spec.max then
		table.insert(problems, "min is higher than max")
	end
	return problems
end

local function pickWeighted<T>(list: { T }, weightOf: (T) -> number, random: Random): T?
	local total = 0
	for _, entry in list do
		total += weightOf(entry)
	end
	if total <= 0 then
		return nil
	end
	local roll = random:NextNumber() * total
	for _, entry in list do
		local weight = weightOf(entry)
		roll -= weight
		if weight > 0 and roll < 0 then
			return entry
		end
	end
	-- Rounding can leave a tiny remainder; fall back to the last entry that can be picked.
	for i = #list, 1, -1 do
		if weightOf(list[i]) > 0 then
			return list[i]
		end
	end
	return nil
end

local function rollOnce(spec: Spec, itemById: { [string]: Item }, random: Random): Result
	local limits = spec.roomLimits or {}
	local inRoom: { [string]: number } = {}
	local roomHas: { [string]: boolean } = {}
	local slotUsed: { [string]: boolean } = {}
	local picks: { Pick } = {}
	local total = 0

	local function freeIn(room: string): number
		return (limits[room] or math.huge) - (inRoom[room] or 0)
	end
	local function fill(spot: Spot): boolean
		local room = spot.room or NO_ROOM
		if freeIn(room) < 1 or (spot.slot and slotUsed[spot.slot]) then
			return false
		end
		local choices = {}
		for _, id in spot.items do
			if spec.allowRepeats or not roomHas[room .. "\0" .. id] then
				table.insert(choices, itemById[id])
			end
		end
		local item = pickWeighted(choices, function(entry)
			return entry.weight or 1
		end, random)
		if not item then
			return false
		end
		local value = item.value or 0
		table.insert(picks, { spot = spot.id, room = room, item = item.id, value = value })
		total += value
		inRoom[room] = (inRoom[room] or 0) + 1
		roomHas[room .. "\0" .. item.id] = true
		if spot.slot then
			slotUsed[spot.slot] = true
		end
		return true
	end

	local rest: { Spot } = {}
	for _, spot in spec.spots do
		if spot.always then
			fill(spot)
		else
			table.insert(rest, spot)
		end
	end
	local min = spec.min or spec.max or #spec.spots
	local goal = random:NextInteger(min, math.max(min, spec.max or min))
	while #picks < goal and #rest > 0 do
		-- Rooms with more space left are more likely, so loot spreads out instead of filling one room.
		local spot = pickWeighted(rest, function(entry)
			return math.clamp(freeIn(entry.room or NO_ROOM), 0, 100)
		end, random)
		if not spot then
			break
		end
		fill(spot)
		table.remove(rest, table.find(rest, spot) :: number)
	end
	return { picks = picks, value = total }
end

local function prepare(spec: Spec): { [string]: Item }
	local problems = LootBudget.validate(spec)
	if #problems > 0 then
		error("LootBudget: " .. table.concat(problems, "; "), 3)
	end
	local itemById = {}
	for _, item in spec.items do
		itemById[item.id] = item
	end
	return itemById
end

function LootBudget.roll(spec: Spec, random: Random?): Result
	return rollOnce(spec, prepare(spec), random or Random.new())
end

-- Rolls many times and adds it up. The same seed gives the same answer, so you can compare two versions of a spec.
function LootBudget.simulate(spec: Spec, runs: number?, seed: number?): Stats
	local itemById = prepare(spec)
	local random, count = Random.new(seed or 1), math.max(1, runs or 1000)
	local values: { number } = {}
	local sum, picked = 0, 0
	local items: { [string]: any }, rooms: { [string]: number } = {}, {}
	for id in itemById do
		items[id] = { chance = 0, perRun = 0 }
	end
	for _ = 1, count do
		local result = rollOnce(spec, itemById, random)
		table.insert(values, result.value)
		sum += result.value
		picked += #result.picks
		local seen = {}
		for _, pick in result.picks do
			items[pick.item].perRun += 1 / count
			rooms[pick.room] = (rooms[pick.room] or 0) + pick.value / count
			if not seen[pick.item] then
				seen[pick.item] = true
				items[pick.item].chance += 1 / count
			end
		end
	end
	table.sort(values)
	local function at(share: number): number
		return values[math.clamp(math.ceil(share * count), 1, count)]
	end
	return {
		runs = count,
		average = sum / count,
		median = at(0.5), low = at(0.1), high = at(0.9), lowest = values[1], highest = values[count],
		averageCount = picked / count,
		items = items,
		rooms = rooms,
	}
end

function LootBudget.report(stats: Stats): string
	local lines = {
		string.format("%d runs: %.1f items worth %.0f on average", stats.runs, stats.averageCount, stats.average),
		string.format("8 in 10 runs are worth %.0f to %.0f (lowest %.0f, highest %.0f)", stats.low, stats.high, stats.lowest, stats.highest),
	}
	local function sortedKeys(map: { [string]: any }, valueOf: (any) -> number): { string }
		local keys = {}
		for key in map do
			table.insert(keys, key)
		end
		table.sort(keys, function(a, b)
			local x, y = valueOf(map[a]), valueOf(map[b])
			return if x == y then a < b else x > y
		end)
		return keys
	end
	for _, room in sortedKeys(stats.rooms, function(v) return v end) do
		table.insert(lines, string.format("  room %-20s %8.0f", room, stats.rooms[room]))
	end
	for _, id in sortedKeys(stats.items, function(v) return v.chance end) do
		local item = stats.items[id]
		table.insert(lines, string.format("  item %-20s %7.1f%% of runs, %.2f per run", id, item.chance * 100, item.perRun))
	end
	return table.concat(lines, "\n")
end

return LootBudget

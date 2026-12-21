--!strict
-- RoadNet: a map of roads, and the shortest way along them.
--
--   local net = RoadNet.new({
--       nodes = { A = Vector3.new(0, 0, 0), B = Vector3.new(200, 0, 0), C = Vector3.new(200, 0, 150) },
--       roads = { { "A", "B" }, { "B", "C" } },
--   })
--   local points = net:route(car.Position, house.Position, { facing = car.CFrame.LookVector })

local RoadNet = {}
RoadNet.__index = RoadNet

export type RoadSpec = { [any]: any } -- { from, to, via = { Vector3 }?, oneWay = boolean? }
export type Place = { road: number, segment: number, t: number, point: Vector3, distance: number }
type Arc = { from: string, to: string, points: { Vector3 }, length: number }

local U_TURN_COST = 2000

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function lengthOf(points: { Vector3 }): number
	local total = 0
	for i = 2, #points do
		total += (points[i] - points[i - 1]).Magnitude
	end
	return total
end

local function reversed(points: { Vector3 }): { Vector3 }
	local out = {}
	for i = #points, 1, -1 do
		table.insert(out, points[i])
	end
	return out
end

local function direction(points: { Vector3 }, atEnd: boolean): Vector3?
	local first, last, step = 2, #points, 1
	if atEnd then
		first, last, step = #points, 2, -1
	end
	for i = first, last, step do
		local d = flat(points[i] - points[i - 1])
		if d.Magnitude > 0.01 then
			return d.Unit
		end
	end
	return nil
end

function RoadNet.new(spec: { nodes: { [string]: Vector3 }, roads: { RoadSpec } })
	local self = setmetatable({ nodes = spec.nodes, roads = {} :: { any }, _arcs = {} :: { Arc } }, RoadNet)
	for index, road in spec.roads do
		local from, to = road[1], road[2]
		for _, name in { from, to } do
			if not spec.nodes[name] then
				error(string.format("road %d uses node %q, which does not exist", index, tostring(name)), 2)
			end
		end
		local points = { spec.nodes[from] }
		for _, point in road.via or {} do
			table.insert(points, point)
		end
		table.insert(points, spec.nodes[to])
		local length = lengthOf(points)
		table.insert(self.roads, { from = from, to = to, points = points, oneWay = road.oneWay == true })
		table.insert(self._arcs, { from = from, to = to, points = points, length = length })
		if not road.oneWay then
			table.insert(self._arcs, { from = to, to = from, points = reversed(points), length = length })
		end
	end
	return self
end

-- Builds a net from a folder of Parts you place in Studio. Each Part is a node, and its string attribute "Roads" lists
-- the nodes it connects to: "B, C". Add ">" for one way: "B, >C". List each road once.
function RoadNet.fromFolder(folder: Instance)
	local nodes, roads = {}, {}
	for _, part in folder:GetChildren() do
		if part:IsA("BasePart") then
			if nodes[part.Name] then
				error(string.format("two nodes are called %q", part.Name), 2)
			end
			nodes[part.Name] = part.Position
			for name in ((part:GetAttribute("Roads") :: string?) or ""):gmatch("[^,]+") do
				local oneWay, to = name:match("^%s*(>?)%s*(.-)%s*$")
				if to ~= "" then
					table.insert(roads, { part.Name, to, oneWay = oneWay == ">" })
				end
			end
		end
	end
	return RoadNet.new({ nodes = nodes, roads = roads })
end

-- The nearest spot on any road.
function RoadNet.nearest(self: any, position: Vector3): Place?
	local best: Place? = nil
	for index, road in self.roads do
		for i = 1, #road.points - 1 do
			local a, b = road.points[i], road.points[i + 1]
			local along = b - a
			local squared = along:Dot(along)
			local t = if squared > 0 then math.clamp((position - a):Dot(along) / squared, 0, 1) else 0
			local point = a + along * t
			local distance = (position - point).Magnitude
			if not best or distance < best.distance then
				best = { road = index, segment = i, t = t, point = point, distance = distance }
			end
		end
	end
	return best
end

-- From a place to the two ends of its road.
local function toEnds(road: any, place: Place): ({ Vector3 }, { Vector3 })
	local back, ahead = { place.point }, { place.point }
	for i = place.segment, 1, -1 do
		table.insert(back, road.points[i])
	end
	for i = place.segment + 1, #road.points do
		table.insert(ahead, road.points[i])
	end
	return back, ahead
end

-- The points to drive through from one position to another, or nil if there is no way. Options:
--   facing: which way the car points now. It will rather go round the block than turn on the spot.
--   uTurnCost: how many studs of detour a U-turn is worth (default 2000)
function RoadNet.route(self: any, from: Vector3, to: Vector3, options: { facing: Vector3?, uTurnCost: number? }?): { Vector3 }?
	local start, goal = self:nearest(from), self:nearest(to)
	if not start or not goal then
		return nil
	end
	local opts: any = options or {}
	local uTurnCost = opts.uTurnCost or U_TURN_COST
	local facing: Vector3? = opts.facing and flat(opts.facing)
	if facing and facing.Magnitude < 0.01 then
		facing = nil
	end

	-- A state is "just drove these points and arrived at this node", because what a turn costs depends on how you
	-- arrived, not only on where you are.
	local open, best = {}, {}
	local function turnCost(incoming: Vector3?, points: { Vector3 }): number
		local outgoing = direction(points, false)
		return if incoming and outgoing and incoming.Unit:Dot(outgoing) < -0.7 then uTurnCost else 0
	end
	local function push(key: any, node: string?, points: { Vector3 }, cost: number, previous: any)
		if not best[key] or cost < best[key].cost then
			best[key] = { key = key, node = node, points = points, cost = cost, previous = previous }
			open[key] = best[key]
		end
	end

	local startRoad, goalRoad = self.roads[start.road], self.roads[goal.road]
	local back, ahead = toEnds(startRoad, start)
	push("ahead", startRoad.to, ahead, lengthOf(ahead) + turnCost(facing, ahead), nil)
	if not startRoad.oneWay then
		push("back", startRoad.from, back, lengthOf(back) + turnCost(facing, back), nil)
	end
	local goalBack, goalAhead = toEnds(goalRoad, goal)
	local fromStartNode, fromEndNode = reversed(goalBack), reversed(goalAhead)

	if start.road == goal.road then
		local goalIsAhead = goal.segment + goal.t >= start.segment + start.t
		if goalIsAhead or not startRoad.oneWay then
			local points = { start.point }
			if goalIsAhead then
				for i = start.segment + 1, goal.segment do
					table.insert(points, startRoad.points[i])
				end
			else
				for i = start.segment, goal.segment + 1, -1 do
					table.insert(points, startRoad.points[i])
				end
			end
			table.insert(points, goal.point)
			push("goal", nil, points, lengthOf(points) + turnCost(facing, points), nil)
		end
	end

	while true do
		local state: any = nil
		for _, candidate in open do
			if not state or candidate.cost < state.cost then
				state = candidate
			end
		end
		if not state then
			return nil
		end
		open[state.key] = nil
		if state.key == "goal" then
			local legs = {}
			while state do
				table.insert(legs, 1, state.points)
				state = state.previous
			end
			local out: { Vector3 } = {}
			for _, leg in legs do
				for _, point in leg do
					if #out == 0 or (out[#out] - point).Magnitude > 0.1 then
						table.insert(out, point)
					end
				end
			end
			return out
		end
		local incoming = direction(state.points, true)
		if state.node == goalRoad.from then
			push("goal", nil, fromStartNode, state.cost + lengthOf(fromStartNode) + turnCost(incoming, fromStartNode), state)
		end
		if state.node == goalRoad.to and not goalRoad.oneWay then
			push("goal", nil, fromEndNode, state.cost + lengthOf(fromEndNode) + turnCost(incoming, fromEndNode), state)
		end
		for index, arc in self._arcs do
			if arc.from == state.node then
				push(index, arc.to, arc.points, state.cost + arc.length + turnCost(incoming, arc.points), state)
			end
		end
	end
end

return RoadNet

--!strict
-- A building grid on top of a part. Use the same one on the server and the client.
-- The client only sends whole numbers: which item, which cell and how it is turned. The server works out the rest,
-- so nobody can place things in walls, outside their plot or half a stud off.
--
--	local grid = Grid.new(workspace.Plot, 4)
--	local ok, reason = grid:place("sofa1", "Sofa", Vector3.new(8, 4, 4), 3, 0, 1)

export type Item = { id: string, kind: string, x: number, z: number, turn: number, w: number, d: number, size: Vector3 }

local Grid = {}
Grid.__index = Grid

local function whole(value: any): boolean
	return type(value) == "number" and value == value and math.abs(value) < 1e6 and value % 1 == 0
end

function Grid.new(plot: BasePart, cell: number)
	if cell <= 0 then
		error("cell must be more than 0", 2)
	end
	return setmetatable({
		plot = plot,
		cell = cell,
		columns = math.floor(plot.Size.X / cell + 1e-3),
		rows = math.floor(plot.Size.Z / cell + 1e-3),
		items = {} :: { [string]: Item },
		_taken = {} :: { [number]: string },
	}, Grid) :: any
end

-- How many cells something covers. A quarter turn swaps the sides, which is where most grids go wrong.
function Grid.footprint(self: any, size: Vector3, turn: number): (number, number)
	local w = math.max(1, math.ceil(size.X / self.cell - 0.01))
	local d = math.max(1, math.ceil(size.Z / self.cell - 0.01))
	if turn % 2 == 1 then
		return d, w
	end
	return w, d
end

-- The cell to place at when the mouse points at this position. Keeps the whole item on the plot.
function Grid.cellAt(self: any, position: Vector3, size: Vector3, turn: number): (number, number)
	local w, d = self:footprint(size, turn)
	local at = self.plot.CFrame:PointToObjectSpace(position)
	local x = math.round((at.X + self.columns * self.cell / 2) / self.cell - w / 2)
	local z = math.round((at.Z + self.rows * self.cell / 2) / self.cell - d / 2)
	return math.clamp(x, 0, math.max(0, self.columns - w)), math.clamp(z, 0, math.max(0, self.rows - d))
end

-- Where the middle of the item goes, standing on top of the plot.
function Grid.cframe(self: any, size: Vector3, x: number, z: number, turn: number): CFrame
	local w, d = self:footprint(size, turn)
	return self.plot.CFrame
		* CFrame.new(
			(x + w / 2 - self.columns / 2) * self.cell,
			self.plot.Size.Y / 2 + size.Y / 2,
			(z + d / 2 - self.rows / 2) * self.cell
		)
		* CFrame.Angles(0, turn * math.pi / 2, 0)
end

-- Safe to call with anything a player sends. ignore is the id of an item that is being moved.
function Grid.canPlace(self: any, size: Vector3, x: any, z: any, turn: any, ignore: string?): (boolean, string?)
	if not (whole(x) and whole(z) and whole(turn)) or turn < 0 or turn > 3 then
		return false, "bad request"
	end
	local w, d = self:footprint(size, turn)
	if x < 0 or z < 0 or x + w > self.columns or z + d > self.rows then
		return false, "outside the plot"
	end
	for column = x, x + w - 1 do
		for row = z, z + d - 1 do
			local id = self._taken[row * self.columns + column]
			if id and id ~= ignore then
				return false, "something is there"
			end
		end
	end
	return true, nil
end

function Grid._mark(self: any, item: Item, id: string?)
	for column = item.x, item.x + item.w - 1 do
		for row = item.z, item.z + item.d - 1 do
			self._taken[row * self.columns + column] = id
		end
	end
end

-- Puts an item on the grid, or moves the one with this id. Nothing changes if it doesn't fit.
function Grid.place(self: any, id: string, kind: string, size: Vector3, x: any, z: any, turn: any): (boolean, string?)
	local ok, reason = self:canPlace(size, x, z, turn, id)
	if not ok then
		return false, reason
	end
	self:remove(id)
	local w, d = self:footprint(size, turn)
	local item = { id = id, kind = kind, x = x, z = z, turn = turn, w = w, d = d, size = size }
	self.items[id] = item
	self:_mark(item, id)
	return true, nil
end

function Grid.remove(self: any, id: string): Item?
	local item = self.items[id]
	if item then
		self:_mark(item, nil)
		self.items[id] = nil
	end
	return item
end

-- The item on the cell at this position, for picking things up.
function Grid.itemAt(self: any, position: Vector3): Item?
	local at = self.plot.CFrame:PointToObjectSpace(position)
	local x = math.floor(at.X / self.cell + self.columns / 2)
	local z = math.floor(at.Z / self.cell + self.rows / 2)
	if x < 0 or z < 0 or x >= self.columns or z >= self.rows then
		return nil
	end
	local id = self._taken[z * self.columns + x]
	return if id then self.items[id] else nil
end

-- A small table for your data store: { { id, kind, x, z, turn }, ... }
function Grid.save(self: any): { { any } }
	local list = {}
	for _, item in self.items do
		table.insert(list, { item.id, item.kind, item.x, item.z, item.turn } :: { any })
	end
	table.sort(list, function(a, b)
		return a[1] < b[1]
	end)
	return list
end

-- Loads a saved plot. Returns what no longer fits, so you can give those items back instead of losing them.
function Grid.load(self: any, saved: { { any } }, sizeOf: (kind: string) -> Vector3?): { { any } }
	for id in self.items do
		self:remove(id)
	end
	local left = {}
	for _, entry in saved do
		local size = sizeOf(entry[2])
		if not size or not self:place(entry[1], entry[2], size, entry[3], entry[4], entry[5]) then
			table.insert(left, entry)
		end
	end
	return left
end

return Grid

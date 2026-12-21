--!strict
-- The see-through preview that follows the mouse or finger. Use it from a LocalScript.
--
--	local ghost = Ghost.new(grid, template)
--	ghost:moveTo(position)      every frame
--	ghost:turn()                when the player presses R
--	ghost.ok, ghost.x, ghost.z, ghost.turned

local GOOD, BAD = Color3.fromRGB(90, 220, 130), Color3.fromRGB(235, 80, 80)

local Ghost = {}
Ghost.__index = Ghost

function Ghost.new(grid: any, template: Model, ignore: string?)
	local model = template:Clone()
	for _, inst in model:GetDescendants() do
		if inst:IsA("BasePart") then
			inst.Anchored = true
			inst.CanCollide, inst.CanTouch, inst.CanQuery, inst.CastShadow = false, false, false, false
			inst.Transparency = math.max(inst.Transparency, 0.4)
		elseif inst:IsA("BaseScript") then
			inst.Enabled = false
		end
	end
	local outline = Instance.new("Highlight")
	outline.FillTransparency = 0.6
	outline.Parent = model
	model.Name = "PlacementGhost"
	model.Parent = workspace
	return setmetatable({
		grid = grid, model = model, outline = outline, size = model:GetExtentsSize(), ignore = ignore,
		turned = 0, x = 0, z = 0, ok = false, reason = nil :: string?,
		_offset = model:GetBoundingBox():ToObjectSpace(model:GetPivot()),
	}, Ghost) :: any
end

function Ghost.moveTo(self: any, position: Vector3)
	self._position = position
	self.x, self.z = self.grid:cellAt(position, self.size, self.turned)
	self.ok, self.reason = self.grid:canPlace(self.size, self.x, self.z, self.turned, self.ignore)
	self.model:PivotTo(self.grid:cframe(self.size, self.x, self.z, self.turned) * self._offset)
	local color = if self.ok then GOOD else BAD
	self.outline.FillColor, self.outline.OutlineColor = color, color
end

function Ghost.turn(self: any)
	self.turned = (self.turned + 1) % 4
	if self._position then
		self:moveTo(self._position)
	end
end

function Ghost.destroy(self: any)
	self.model:Destroy()
end

return Ghost

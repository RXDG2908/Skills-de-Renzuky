-- Turns an imported voxel item into a Tool the player holds. Run in Edit mode, after <Name>_setup.luau.
-- The item must be modelled standing up, handle at the bottom (like examples/espada.py). The original stays in the Workspace.
local NAME = "@NAME@"
local GRIP = 1.6 -- studs from the bottom of the item to the middle of the hand
local LENGTH = nil -- studs from end to end once in the hand; nil keeps its size. A sword: 5 to 7
local TILT = 15 -- degrees the top leans forward
local TURN = 90 -- 90: the edge of a blade looks forward; 0: its flat side (staffs, potions)
local COOLDOWN = 0.5 -- seconds between swings

local source = workspace:FindFirstChild(NAME)
assert(source and source:IsA("Model") and source.PrimaryPart, NAME .. " must be a Model in the Workspace with a PrimaryPart")
local model = source:Clone()
local _, size = model:GetBoundingBox()
local grip = GRIP
if LENGTH then
	model:ScaleTo(model:GetScale() * LENGTH / size.Y)
	grip *= LENGTH / size.Y
end
local box
box, size = model:GetBoundingBox()

local tool = Instance.new("Tool")
tool.Name = NAME
tool.CanBeDropped = false
local handle = Instance.new("Part")
handle.Name = "Handle"
handle.Size = Vector3.new(0.3, 0.8, 0.3)
handle.Transparency = 1
handle.CanCollide = false
handle.Massless = true
handle.CFrame = model.PrimaryPart.CFrame.Rotation + (box.Position + Vector3.new(0, grip - size.Y / 2, 0))
handle.Parent = tool
model.Parent = tool
for _, p in model:GetDescendants() do
	if p:IsA("BasePart") then
		p.Anchored = false
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Massless = true
	end
end
local weld = Instance.new("WeldConstraint")
weld.Part0, weld.Part1, weld.Parent = handle, model.PrimaryPart, handle
tool.Grip = CFrame.Angles(0, -math.rad(TURN), 0) * CFrame.Angles(math.rad(TILT), 0, 0)

local script_ = Instance.new("Script")
script_.Name = "Swing"
script_.Source = string.format(
	[[
-- The click: plays Roblox's slash and tells the model, so its sound (event "attack") starts. Damage goes here, on the server.
local tool = script.Parent
local model = tool:FindFirstChildWhichIsA("Model")
local last = 0
tool.Activated:Connect(function()
	if os.clock() - last < %g then
		return
	end
	last = os.clock()
	local anim = Instance.new("StringValue")
	anim.Name = "toolanim"
	anim.Value = "Slash"
	anim.Parent = tool
	model:SetAttribute("Attack", workspace:GetServerTimeNow())
end)
]],
	COOLDOWN
)
script_.Parent = tool
tool.Parent = game:GetService("StarterPack")
print(NAME .. ": tool ready in StarterPack")

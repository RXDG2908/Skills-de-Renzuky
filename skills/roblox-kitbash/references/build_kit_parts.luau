--!strict
--[[
  build_kit_parts.luau  -  blockout builder for Roblox Studio

  STATUS: OPTIONAL and UNTESTED. Try it in an empty place first and keep a backup
  of your work. The by-hand steps in STUDIO_WALKTHROUGH.md are the default path.
  (It was written to follow the current Roblox API docs, but nobody has run it
  here yet. If something errors, read the Output window and fix the kit table.)

  WHAT IT DOES
    Reads the KIT table below and builds one Model of plain blockout Parts:
      - every part is Anchored
      - CanCollide, CanQuery and CanTouch are OFF (blockout parts are decoration)
      - the Model gets a PrimaryPart (the pivot part you name in PIVOT_PART)
      - every part gets an Attribute "KitPart" with the kit part it is a copy of
      - the whole build is ONE undo step: press Ctrl+Z once to remove it

  HOW TO USE
    1. Open an EMPTY place (File > New > Baseplate), not your real game.
    2. View > Command Bar (turn it on if you do not see it).
    3. Copy this whole file, paste it into the command bar, press Enter.
       (The command bar may only take one line at a time in some Studio versions.
       If so, create a Script in ServerScriptService, paste this there, and use
       the "Run" button in Studio's Home or Script tab, then delete the Script.
       Menu names may differ by Studio version.)
    4. Look in Workspace for the new Model (named MODEL_NAME below).

  HOW TO CHANGE IT
    Edit MODEL_NAME, PIVOT_PART, ORIGIN and the KIT table. Nothing else.

  CONVENTIONS (the same as METHOD.md, in the same folder as this file)
    - 1 unit = 1 stud. A Roblox character is about 5 studs tall.
    - position = where the CENTER of the part is, relative to ORIGIN.
      Y is up. In this example the barrel points toward -Z, and the example is the
      CrateTurret from worked_example.md (same folder as this file).
    - size = {X, Y, Z} in studs as you see the part in the model:
      the box it would fit inside.
    - shape = "Block", "Cylinder", "Ball" or "Wedge".
    - Cylinders: Roblox cylinders are tall along their own X axis. To avoid
      confusion, give the size as it looks in the model and add axis = "X",
      "Y" or "Z" (default "Y") to say which way the cylinder points.
      The two other size numbers should be equal (the diameter).
    - color = {r, g, b}, each 0 to 255.
    - material = any Enum.Material name, for example "Metal" or "SmoothPlastic".
]]

------------------------------------------------------------------------------
-- 1) EDIT THIS PART
------------------------------------------------------------------------------

local MODEL_NAME = "CrateTurret"
local PIVOT_PART = "CrateTurret_Base" -- must match one "name" in the KIT table (the worked example uses the base)
local ORIGIN = Vector3.new(0, 0, 0) -- shifts the whole model; the Baseplate top is y = 0

type KitPart = {
	name: string, -- unique name of this copy in the model (must be unique)
	kit: string, -- the kit part it is a copy of (name in parts_kit_example.json)
	shape: string, -- "Block" | "Cylinder" | "Ball" | "Wedge"
	size: { number }, -- {x, y, z}
	position: { number }, -- {x, y, z}, center of the part, relative to ORIGIN
	color: { number }, -- {r, g, b} 0..255
	material: string, -- Enum.Material name
	axis: string?, -- Cylinders only: "X", "Y" (default) or "Z"
}

-- This is the model built in worked_example.md (CrateTurret, 12 parts:
-- 8 different kit parts, some used more than once). `kit` is the kit part name from
-- parts_kit_example.json, `name` is the part name in the model
-- (CrateTurret_Base ... as listed in worked_example.md, Step 6).
-- Sizes are the kit sizes from the JSON. Positions are the center of each part
-- (origin = bottom center of the base, Y up, barrel toward -Z), the same numbers
-- as Steps 3 and 4 of the worked example. Every socket joint overlaps by
-- 0.05 to 0.1 studs, as the method asks:
--   ring bottom 1.90 vs base top 2.00 (0.10); head bottom 2.10 vs ring top 2.20 (0.10);
--   barrel rear z -1.10 vs head front z -1.20 (0.10); vent straddles the head back
--   (0.05 inside); light bottom 3.65 vs head top 3.70 (0.05).
-- The colors are made-up examples (the JSON only names wood, dark grey and orange).
-- Kit parts NOT used by this model (kept in the kit for the next model, so they are
-- not in this table): base_drum, base_wedge, barrel_twin, nozzle_flare.
-- Use the numbers from your own kit when you change this table.
local WOOD = { 160, 112, 64 }
local DARK = { 58, 60, 66 }
local ORANGE = { 255, 140, 0 }

local KIT: { KitPart } = {
	{
		name = "CrateTurret_Base",
		kit = "base_crate",
		shape = "Block",
		size = { 3.0, 2.0, 3.0 },
		position = { 0, 1.0, 0 }, -- y 0 to 2.0
		color = WOOD,
		material = "SmoothPlastic",
	},
	{
		name = "CrateTurret_Ring",
		kit = "swivel_ring",
		shape = "Cylinder",
		axis = "Y",
		size = { 1.6, 0.3, 1.6 },
		position = { 0, 2.05, 0 }, -- y 1.90 to 2.20, overlaps the base top (2.0) by 0.1
		color = DARK,
		material = "Metal",
	},
	{
		name = "CrateTurret_Head",
		kit = "head_box",
		shape = "Block",
		size = { 1.8, 1.6, 2.4 },
		position = { 0, 2.9, 0 }, -- y 2.10 to 3.70, overlaps the ring top (2.2) by 0.1
		color = DARK,
		material = "Metal",
	},
	{
		name = "CrateTurret_Barrel",
		kit = "barrel_thin",
		shape = "Cylinder",
		axis = "Z",
		size = { 0.4, 0.4, 4.8 },
		position = { 0, 2.9, -3.5 }, -- z -5.9 to -1.1, overlaps the head front (z = -1.2) by 0.1
		color = DARK,
		material = "Metal",
	},
	{
		name = "CrateTurret_Strap1",
		kit = "strap_band",
		shape = "Block",
		size = { 0.15, 1.9, 0.4 },
		position = { 1.5, 1.0, 1.5 }, -- on a vertical crate corner; 0.1 shorter than the crate
		color = DARK,
		material = "Metal",
	},
	{
		name = "CrateTurret_Strap2",
		kit = "strap_band",
		shape = "Block",
		size = { 0.15, 1.9, 0.4 },
		position = { -1.5, 1.0, 1.5 },
		color = DARK,
		material = "Metal",
	},
	{
		name = "CrateTurret_Strap3",
		kit = "strap_band",
		shape = "Block",
		size = { 0.15, 1.9, 0.4 },
		position = { 1.5, 1.0, -1.5 },
		color = DARK,
		material = "Metal",
	},
	{
		name = "CrateTurret_Strap4",
		kit = "strap_band",
		shape = "Block",
		size = { 0.15, 1.9, 0.4 },
		position = { -1.5, 1.0, -1.5 },
		color = DARK,
		material = "Metal",
	},
	{
		name = "CrateTurret_Collar1",
		kit = "barrel_collar",
		shape = "Cylinder",
		axis = "Z",
		size = { 0.6, 0.6, 0.3 },
		position = { 0, 2.9, -2.3 }, -- at barrel socket collar_1, wraps around the barrel
		color = DARK,
		material = "Metal",
	},
	{
		name = "CrateTurret_Collar2",
		kit = "barrel_collar",
		shape = "Cylinder",
		axis = "Z",
		size = { 0.6, 0.6, 0.3 },
		position = { 0, 2.9, -4.7 }, -- at barrel socket collar_2
		color = DARK,
		material = "Metal",
	},
	{
		name = "CrateTurret_Vent",
		kit = "vent_panel",
		shape = "Block",
		size = { 0.9, 0.6, 0.1 },
		position = { 0, 2.9, 1.2 }, -- on the back of the head (z 1.15 to 1.25, head back at 1.2)
		color = DARK,
		material = "Metal",
	},
	{
		name = "CrateTurret_Light",
		kit = "accent_light",
		shape = "Block",
		size = { 0.35, 0.35, 0.35 },
		position = { 0, 3.825, 0.4 }, -- y 3.65 to 4.00, bottom 0.05 inside the head top (3.7)
		color = ORANGE,
		material = "Neon",
	},
}
------------------------------------------------------------------------------
-- 2) THE BUILDER (you normally do not need to edit below this line)
------------------------------------------------------------------------------

local ChangeHistoryService = game:GetService("ChangeHistoryService")
local Selection = game:GetService("Selection")

local function toVector3(t: { number }, label: string): Vector3
	local x, y, z = t[1], t[2], t[3]
	if x == nil or y == nil or z == nil then
		error(label .. " needs three numbers {x, y, z}")
	end
	return Vector3.new(x, y, z)
end

local function toColor3(t: { number }, label: string): Color3
	local r, g, b = t[1], t[2], t[3]
	if r == nil or g == nil or b == nil then
		error(label .. " needs three numbers {r, g, b}")
	end
	return Color3.fromRGB(r, g, b)
end

local function toMaterial(name: string): Enum.Material
	local ok, result = pcall(function()
		return (Enum.Material :: any)[name]
	end)
	if ok and typeof(result) == "EnumItem" then
		return result :: any
	end
	warn(`Unknown material "{name}", using Plastic`)
	return Enum.Material.Plastic
end

-- Returns the Size to store on the Part and the extra rotation, so that the
-- part LOOKS like the size you wrote in the kit table.
local function sizeAndRotation(item: KitPart): (Vector3, CFrame)
	local visible = toVector3(item.size, item.name .. ".size")
	if item.shape ~= "Cylinder" then
		return visible, CFrame.identity
	end
	-- A Roblox cylinder runs along its own X axis (Size.X is the length).
	local axis = item.axis or "Y"
	if axis == "X" then
		return visible, CFrame.identity
	elseif axis == "Y" then
		-- length is the visible Y; rotate 90 degrees around Z so X points up
		return Vector3.new(visible.Y, visible.X, visible.Z), CFrame.Angles(0, 0, math.rad(90))
	elseif axis == "Z" then
		-- length is the visible Z; rotate 90 degrees around Y so X points along Z
		return Vector3.new(visible.Z, visible.Y, visible.X), CFrame.Angles(0, math.rad(90), 0)
	end
	error(`{item.name}: axis must be "X", "Y" or "Z"`)
end

local function makePart(item: KitPart): BasePart
	local part: BasePart
	if item.shape == "Wedge" then
		part = Instance.new("WedgePart")
	else
		local p = Instance.new("Part")
		if item.shape == "Block" then
			p.Shape = Enum.PartType.Block
		elseif item.shape == "Cylinder" then
			p.Shape = Enum.PartType.Cylinder
		elseif item.shape == "Ball" then
			p.Shape = Enum.PartType.Ball
		else
			error(`{item.name}: shape must be Block, Cylinder, Ball or Wedge (got "{item.shape}")`)
		end
		part = p
	end

	local size, rotation = sizeAndRotation(item)
	part.Name = item.name
	part.Size = size
	part.Color = toColor3(item.color, item.name .. ".color")
	part.Material = toMaterial(item.material)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.CFrame = CFrame.new(ORIGIN + toVector3(item.position, item.name .. ".position")) * rotation
	return part
end

local function build(): Model
	local model = Instance.new("Model")
	model.Name = MODEL_NAME

	local seen: { [string]: boolean } = {}
	local pivot: BasePart? = nil
	for _, item in KIT do
		if seen[item.name] then
			error(`Duplicate part name "{item.name}" in KIT. Names must be unique.`)
		end
		seen[item.name] = true
		local part = makePart(item)
		part.Parent = model
		if item.name == PIVOT_PART then
			pivot = part
		end
	end

	if pivot == nil then
		error(`PIVOT_PART "{PIVOT_PART}" is not in the KIT table`)
	end
	model.PrimaryPart = pivot
	model.Parent = workspace
	return model
end

-- Record everything as one undo step (Ctrl+Z removes the whole model).
local recording = ChangeHistoryService:TryBeginRecording("Build kit parts", "Build kit parts")
local ok, result = pcall(build)

if ok then
	local model = result :: Model
	Selection:Set({ model })
	if recording then
		ChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
	end
	print(`Built "{model.Name}" with {#model:GetChildren()} parts. PrimaryPart: {PIVOT_PART}. Ctrl+Z undoes it.`)
else
	if recording then
		ChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Cancel)
	end
	warn("build_kit_parts failed, nothing was kept: " .. tostring(result))
end

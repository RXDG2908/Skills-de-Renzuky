-- audit-ui: measures the live UI against the roblox-ui budgets.
--
-- Run during a playtest in the CLIENT datamodel (Studio MCP execute_luau, or the
-- command bar). In Edit mode it reads StarterGui instead, where layout numbers
-- are less reliable. It changes nothing. Sizes are for the current viewport, so
-- run it again under the device emulator for phone sizes.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local MIN_TOUCH = 44
local MIN_TEXT = 12
local MAX_LINES_PER_RULE = 10
local GRID_X, GRID_Y = 48, 27

local SKIP_GUIS = { TouchGui = true, Freecam = true, BubbleChat = true, Chat = true }
local DEFAULT_NAMES = { Frame = true, TextLabel = true, TextButton = true, ImageLabel = true, ImageButton = true }
local PLACEHOLDERS = { label = true, button = true, textbox = true, ["title here"] = true, ["lorem ipsum"] = true }

local player = Players.LocalPlayer
local container: Instance?
if RunService:IsRunning() and player then
	container = player:FindFirstChildOfClass("PlayerGui")
else
	container = game:GetService("StarterGui")
end
if not container then
	return "audit-ui: no PlayerGui or StarterGui found"
end

local findings: { [string]: { string } } = {}
local ruleOrder: { string } = {}

local function add(rule: string, message: string)
	if not findings[rule] then
		findings[rule] = {}
		table.insert(ruleOrder, rule)
	end
	table.insert(findings[rule], message)
end

local fonts: { [string]: boolean } = {}
local textSizes: { [string]: boolean } = {}
local radii: { [string]: boolean } = {}
local strokeWidths: { [string]: boolean } = {}
local strokeCount, gradientCount, objectCount, buttonCount = 0, 0, 0, 0
local covered: { [number]: boolean } = {}

local function keys(set: { [string]: boolean }): { string }
	local list = {}
	for key in set do
		table.insert(list, key)
	end
	table.sort(list)
	return list
end

local function pathOf(object: Instance): string
	local parts = {}
	local node: Instance? = object
	while node and node ~= container do
		table.insert(parts, 1, node.Name)
		node = node.Parent
	end
	return table.concat(parts, ".")
end

local function hasSymbol(text: string): boolean
	local ok, found = pcall(function()
		for _, code in utf8.codes(text) do
			if (code >= 0x1F000 and code <= 0x1FAFF) or (code >= 0x2600 and code <= 0x27BF) or (code >= 0x2B00 and code <= 0x2BFF) then
				return true
			end
		end
		return false
	end)
	return ok and found == true
end

-- True when the object draws something a player can see.
local function paints(object: any): boolean
	if object.BackgroundTransparency < 0.9 then
		return true
	end
	if (object:IsA("ImageLabel") or object:IsA("ImageButton")) and object.Image ~= "" and object.ImageTransparency < 0.9 then
		return true
	end
	if (object:IsA("TextLabel") or object:IsA("TextButton")) and object.Text ~= "" and object.TextTransparency < 0.9 then
		return true
	end
	return false
end

local function isFullScreen(object: any, gui: any): boolean
	return object.AbsoluteSize.X >= gui.AbsoluteSize.X * 0.9 and object.AbsoluteSize.Y >= gui.AbsoluteSize.Y * 0.9
end

local function markCoverage(object: any, gui: any)
	local area = gui.AbsoluteSize
	if area.X <= 0 or area.Y <= 0 then
		return
	end
	local from = (object.AbsolutePosition - gui.AbsolutePosition) / area
	local to = from + object.AbsoluteSize / area
	for column = 0, GRID_X - 1 do
		local u = (column + 0.5) / GRID_X
		if u >= from.X and u <= to.X then
			for row = 0, GRID_Y - 1 do
				local v = (row + 0.5) / GRID_Y
				if v >= from.Y and v <= to.Y then
					covered[row * GRID_X + column] = true
				end
			end
		end
	end
end

local function inspectText(object: any, name: string, scale: number)
	local text = object.ContentText
	if object.TextTransparency >= 1 or text == "" then
		return
	end

	if PLACEHOLDERS[string.lower(text)] then
		add("SL-11 placeholder text", `{name} says "{text}"`)
	end
	if hasSymbol(text) then
		add("SL-02 emoji or symbol icon", name)
	end
	fonts[object.FontFace.Family] = true

	if object.TextScaled then
		if not object:FindFirstChildOfClass("UITextSizeConstraint") then
			add("SL-14 TextScaled without constraint", name)
		end
		local height = math.min(object.AbsoluteSize.Y, object.TextBounds.Y)
		if height > 0 and height < MIN_TEXT then
			add("UI-TEXT too small", `{name} renders about {math.floor(height)} px`)
		end
	else
		textSizes[tostring(object.TextSize)] = true
		local real = object.TextSize * scale
		if real < MIN_TEXT then
			add("UI-TEXT too small", `{name} renders about {string.format("%.1f", real)} px`)
		end
	end

	if not object.TextFits then
		add("UI-FIT text does not fit", `{name}: "{string.sub(text, 1, 40)}"`)
	end
end

local function walk(instance: Instance, gui: any, scale: number, scrolling: boolean, buttons: { any })
	for _, child in instance:GetChildren() do
		if not child:IsA("GuiObject") then
			walk(child, gui, scale, scrolling, buttons)
			continue
		end
		local object: any = child
		if not object.Visible then
			continue
		end

		objectCount += 1
		local ownScale = object:FindFirstChildOfClass("UIScale")
		local totalScale = scale * (if ownScale then ownScale.Scale else 1)
		local name = pathOf(object)
		local size = object.AbsoluteSize

		if DEFAULT_NAMES[object.Name] and paints(object) then
			add("SL-12 default instance name", name)
		end

		for _, modifier: any in object:GetChildren() do
			if modifier:IsA("UICorner") then
				radii[`{modifier.CornerRadius.Scale}/{modifier.CornerRadius.Offset}`] = true
			elseif modifier:IsA("UIStroke") and modifier.Enabled and modifier.Transparency < 1 then
				strokeCount += 1
				strokeWidths[tostring(modifier.Thickness)] = true
			elseif modifier:IsA("UIGradient") and modifier.Enabled then
				gradientCount += 1
			end
		end

		local isText = object:IsA("TextLabel") or object:IsA("TextButton") or object:IsA("TextBox")
		if isText then
			inspectText(object, name, totalScale)
		end

		local isButton = object:IsA("GuiButton") and object.Active and object.Interactable
		-- Full-screen buttons are backdrops; blank unselectable ones are input blockers.
		if isButton and not isFullScreen(object, gui) and (object.Selectable or paints(object)) and size.X > 0 then
			buttonCount += 1
			table.insert(buttons, object)
			if size.X < MIN_TOUCH or size.Y < MIN_TOUCH then
				add("UI-TOUCH target under 44 px", `{name} is {math.floor(size.X)}x{math.floor(size.Y)}`)
			end
			if not object.Selectable then
				add("UI-SELECT not reachable by gamepad", name)
			end
		end

		if not scrolling and (isText or object:IsA("GuiButton")) and paints(object) then
			local from = object.AbsolutePosition - gui.AbsolutePosition
			if from.X < -1 or from.Y < -1 or from.X + size.X > gui.AbsoluteSize.X + 1 or from.Y + size.Y > gui.AbsoluteSize.Y + 1 then
				add("UI-OFFSCREEN partly outside its ScreenGui", name)
			end
		end

		if not scrolling and paints(object) and not isFullScreen(object, gui) then
			markCoverage(object, gui)
		end

		walk(object, gui, totalScale, scrolling or object:IsA("ScrollingFrame"), buttons)
	end
end

local guiCount = 0
for _, descendant: any in container:GetDescendants() do
	if not descendant:IsA("ScreenGui") or not descendant.Enabled or SKIP_GUIS[descendant.Name] then
		continue
	end
	guiCount += 1
	if descendant.ResetOnSpawn then
		add("CL-09 ResetOnSpawn is on (fine only if intended)", descendant.Name)
	end

	local buttons: { any } = {}
	walk(descendant, descendant, 1, false, buttons)

	if descendant.ScreenInsets == Enum.ScreenInsets.None and #buttons > 0 then
		add("UI-INSET controls in a gui with no safe-area insets", descendant.Name)
	end

	local limit = math.min(#buttons, 200)
	for i = 1, limit do
		for j = i + 1, limit do
			local a, b = buttons[i], buttons[j]
			if not a:IsDescendantOf(b) and not b:IsDescendantOf(a) then
				local width = math.min(a.AbsolutePosition.X + a.AbsoluteSize.X, b.AbsolutePosition.X + b.AbsoluteSize.X)
					- math.max(a.AbsolutePosition.X, b.AbsolutePosition.X)
				local height = math.min(a.AbsolutePosition.Y + a.AbsoluteSize.Y, b.AbsolutePosition.Y + b.AbsoluteSize.Y)
					- math.max(a.AbsolutePosition.Y, b.AbsolutePosition.Y)
				if width > 4 and height > 4 then
					add("UI-OVERLAP buttons overlap (ignore if a window covers them)", `{pathOf(a)} and {pathOf(b)}`)
				end
			end
		end
	end
end

local total, center = 0, 0
local centerCells = 0
for row = 0, GRID_Y - 1 do
	for column = 0, GRID_X - 1 do
		local u, v = (column + 0.5) / GRID_X, (row + 0.5) / GRID_Y
		local inCenter = u > 1 / 3 and u < 2 / 3 and v > 1 / 3 and v < 2 / 3
		if inCenter then
			centerCells += 1
		end
		if covered[row * GRID_X + column] then
			total += 1
			if inCenter then
				center += 1
			end
		end
	end
end
local coverage = total / (GRID_X * GRID_Y) * 100
local centerCoverage = center / math.max(centerCells, 1) * 100

if coverage > 15 then
	add("SL-17 screen coverage over 15% (close windows to measure the HUD)", `{string.format("%.0f", coverage)}%`)
end
if centerCoverage > 0 then
	add("SL-17 center third is covered", `{string.format("%.0f", centerCoverage)}% of the center`)
end
if buttonCount > 8 then
	add("SL-15 many visible buttons (ignore if a window is open)", tostring(buttonCount))
end
if #keys(fonts) > 2 then
	add("SL-13 more than 2 font families", table.concat(keys(fonts), ", "))
end
if #keys(textSizes) > 5 then
	add("SL-13 more than 5 text sizes", table.concat(keys(textSizes), ", "))
end
if #keys(radii) > 3 then
	add("UI-BUDGET many corner radii (2 plus circles)", table.concat(keys(radii), ", "))
end
if #keys(strokeWidths) > 2 then
	add("SL-05 more than 2 stroke weights", table.concat(keys(strokeWidths), ", "))
end
if strokeCount > 25 then
	add("SL-05 many visible strokes", tostring(strokeCount))
end
if gradientCount > 12 then
	add("SL-06 many visible gradients", tostring(gradientCount))
end

local camera = Workspace.CurrentCamera
local viewport = if camera then camera.ViewportSize else Vector2.zero
local report = {
	`audit-ui: {guiCount} ScreenGuis, {objectCount} visible objects, {buttonCount} buttons, viewport {math.floor(viewport.X)}x{math.floor(viewport.Y)}`,
	string.format("screen coverage %.0f%%, center third %.0f%%", coverage, centerCoverage),
}
if #ruleOrder == 0 then
	table.insert(report, "No measured problems. This does not judge the design: run the five tests.")
end
for _, rule in ruleOrder do
	local list = findings[rule]
	table.insert(report, `{rule} ({#list})`)
	for index = 1, math.min(#list, MAX_LINES_PER_RULE) do
		table.insert(report, "  " .. list[index])
	end
	if #list > MAX_LINES_PER_RULE then
		table.insert(report, `  ... {#list - MAX_LINES_PER_RULE} more`)
	end
end

local text = table.concat(report, "\n")
print(text)
return text

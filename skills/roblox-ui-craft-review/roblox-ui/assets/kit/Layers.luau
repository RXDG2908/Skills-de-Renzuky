--!strict
-- The kit's ScreenGuis. Each holds one root frame sized 1/scale with a UIScale,
-- so the root covers exactly its area while contents are authored in design
-- pixels.

local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Create = require(script.Parent.Create)

export type Layers = {
	hud: Frame,
	scrim: Frame,
	window: Frame,
	toast: Frame,
	scale: () -> number,
	destroy: () -> (),
}

type Profile = { short: number, long: number, min: number, max: number }

-- The design size each device class is authored at, and the scale limits.
local PROFILES: { [string]: Profile } = {
	phone = { short = 390, long = 700, min = 0.85, max = 1.15 },
	tablet = { short = 760, long = 1080, min = 0.85, max = 1.35 },
	desktop = { short = 720, long = 1280, min = 0.75, max = 1.5 },
	tv = { short = 660, long = 1160, min = 1, max = 2 },
}

local function computeScale(viewport: Vector2): number
	local short = math.min(viewport.X, viewport.Y)
	local long = math.max(viewport.X, viewport.Y)

	local profile = PROFILES.desktop
	if GuiService:IsTenFootInterface() then
		profile = PROFILES.tv
	elseif short <= 500 then
		profile = PROFILES.phone
	elseif UserInputService.PreferredInput == Enum.PreferredInput.Touch then
		profile = PROFILES.tablet
	end

	return math.clamp(math.min(short / profile.short, long / profile.long), profile.min, profile.max)
end

local Layers = {}

function Layers.mount(playerGui: Instance): Layers
	local guis: { ScreenGui } = {}
	local scaled: { { root: Frame, uiScale: UIScale } } = {}

	local function layer(name: string, order: number, insets: Enum.ScreenInsets, isScaled: boolean): Frame
		local gui: ScreenGui = Create("ScreenGui", {
			Name = name,
			DisplayOrder = order,
			ResetOnSpawn = false,
			ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
			ScreenInsets = insets,
			Parent = playerGui,
		})
		local root: Frame = Create("Frame", {
			Name = "Root",
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Parent = gui,
		})
		table.insert(guis, gui)
		if isScaled then
			local uiScale: UIScale = Create("UIScale", { Parent = root })
			table.insert(scaled, { root = root, uiScale = uiScale })
		end
		return root
	end

	local safe = Enum.ScreenInsets.CoreUISafeInsets
	local hud = layer("UIKitHud", 10, safe, true)
	local scrim = layer("UIKitScrim", 20, Enum.ScreenInsets.None, false) -- full bleed, no controls
	local window = layer("UIKitWindow", 30, safe, true)
	local toast = layer("UIKitToast", 40, safe, true)

	local current = 1

	local function apply()
		local camera = Workspace.CurrentCamera
		if not camera then
			return
		end
		local viewport = camera.ViewportSize
		if math.min(viewport.X, viewport.Y) < 100 then
			return -- the viewport can report 1x1 during startup
		end
		current = computeScale(viewport)
		for _, entry in scaled do
			entry.uiScale.Scale = current
			entry.root.Size = UDim2.fromScale(1 / current, 1 / current)
		end
	end

	local cameraConnection: RBXScriptConnection? = nil

	local function watchCamera()
		if cameraConnection then
			cameraConnection:Disconnect()
			cameraConnection = nil
		end
		local camera = Workspace.CurrentCamera
		if camera then
			cameraConnection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(apply)
		end
		apply()
	end

	local connections = {
		Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(watchCamera),
		UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(apply),
	}
	watchCamera()

	return {
		hud = hud,
		scrim = scrim,
		window = window,
		toast = toast,
		scale = function(): number
			return current
		end,
		destroy = function()
			if cameraConnection then
				cameraConnection:Disconnect()
				cameraConnection = nil
			end
			for _, connection in connections do
				connection:Disconnect()
			end
			for _, gui in guis do
				gui:Destroy()
			end
		end,
	}
end

return Layers

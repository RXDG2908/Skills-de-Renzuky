--!strict
-- One modal window at a time: scrim, tap outside or B to close, gamepad
-- selection trapped inside and restored afterwards, fits any screen.

local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")

local Button = require(script.Parent.Button)
local Create = require(script.Parent.Create)
local InputMode = require(script.Parent.InputMode)
local Layers = require(script.Parent.Layers)
local Motion = require(script.Parent.Motion)
local Theme = require(script.Parent.Theme)

export type Props = {
	theme: Theme.Theme,
	layers: Layers.Layers,
	title: string,
	name: string?,
	maxSize: Vector2?,
	closeIcon: string?,
	onClose: (() -> ())?,
}

export type Window = {
	body: Frame,
	open: () -> (),
	close: () -> (),
	isOpen: () -> boolean,
	setDefaultSelection: (target: GuiObject?) -> (),
	destroy: () -> (),
}

local CLOSE_ACTION = "UIKit_CloseWindow"

local current: Window? = nil

return function(props: Props): Window
	local theme = props.theme
	local name = props.name or props.title

	local scrim: Frame = Create("Frame", {
		Name = name .. "Scrim",
		BackgroundColor3 = theme.color.scrim,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		Visible = false,
		Parent = props.layers.scrim,
	})

	local holder: Frame = Create("Frame", {
		Name = name,
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Visible = false,
		Parent = props.layers.window,
	})

	local outside: TextButton = Create("TextButton", {
		Name = "Outside",
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Selectable = false,
		Size = UDim2.fromScale(1, 1),
		Text = "",
		ZIndex = 1,
		Parent = holder,
	})

	local panel: Frame = Create("Frame", {
		Name = "Panel",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -theme.space.xl, 1, -theme.space.xl),
		BackgroundColor3 = theme.color.surface,
		BorderSizePixel = 0,
		SelectionGroup = true,
		SelectionBehaviorUp = Enum.SelectionBehavior.Stop,
		SelectionBehaviorDown = Enum.SelectionBehavior.Stop,
		SelectionBehaviorLeft = Enum.SelectionBehavior.Stop,
		SelectionBehaviorRight = Enum.SelectionBehavior.Stop,
		ZIndex = 2,
		Parent = holder,
	})
	Create("UISizeConstraint", { MaxSize = props.maxSize or Vector2.new(640, 440), Parent = panel })
	Create("UICorner", { CornerRadius = UDim.new(0, theme.radius.panel), Parent = panel })
	local panelScale: UIScale = Create("UIScale", { Parent = panel })

	-- Sits behind the content and swallows taps so they never reach `outside`.
	Create("TextButton", {
		Name = "Blocker",
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Selectable = false,
		Size = UDim2.fromScale(1, 1),
		Text = "",
		ZIndex = 1,
		Parent = panel,
	})

	Create("TextLabel", {
		Name = "Title",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(theme.space.l, 0),
		Size = UDim2.new(1, -(theme.size.header + theme.space.l), 0, theme.size.header),
		FontFace = theme.font.display,
		TextSize = theme.text.title,
		TextColor3 = theme.color.text,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Text = props.title,
		ZIndex = 2,
		Parent = panel,
	})

	local api: Window

	local closeButton = Button({
		theme = theme,
		name = "Close",
		text = if props.closeIcon then nil else "X",
		icon = props.closeIcon,
		size = UDim2.fromOffset(theme.size.touch, theme.size.touch),
		anchorPoint = Vector2.new(1, 0),
		position = UDim2.new(1, -theme.space.xs, 0, theme.space.xs),
		parent = panel,
		onActivated = function()
			api.close()
		end,
	})
	closeButton.instance.ZIndex = 2

	local body: Frame = Create("Frame", {
		Name = "Body",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(theme.space.l, theme.size.header),
		Size = UDim2.new(1, -theme.space.l * 2, 1, -(theme.size.header + theme.space.l)),
		ZIndex = 2,
		Parent = panel,
	})

	local opened = false
	local generation = 0
	local previousSelection: GuiObject? = nil
	local defaultSelection: GuiObject? = nil

	local function selectInside()
		GuiService.SelectedObject = defaultSelection or closeButton.instance
	end

	local function open()
		if opened then
			return
		end
		if current and current ~= api then
			current.close()
		end

		opened = true
		generation += 1
		current = api
		previousSelection = GuiService.SelectedObject

		holder.Visible = true
		scrim.Visible = true
		outside.Visible = true

		panelScale.Scale = 0.96
		Motion.to(panelScale, theme.motion.open, { Scale = 1 }, Enum.EasingStyle.Quint)
		Motion.to(scrim, theme.motion.open, {
			BackgroundTransparency = theme.scrimTransparency * GuiService.PreferredTransparency,
		})

		ContextActionService:BindActionAtPriority(CLOSE_ACTION, function(_action: string, state: Enum.UserInputState)
			if state == Enum.UserInputState.Begin then
				api.close()
			end
			return Enum.ContextActionResult.Sink
		end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.ButtonB)

		if InputMode.get() == "gamepad" then
			selectInside()
		end
	end

	local function close()
		if not opened then
			return
		end
		opened = false
		generation += 1
		local mine = generation

		if current == api then
			current = nil
			ContextActionService:UnbindAction(CLOSE_ACTION)
		end

		local selected = GuiService.SelectedObject
		if selected and selected:IsDescendantOf(holder) then
			local previous = previousSelection
			GuiService.SelectedObject = if previous and previous:IsDescendantOf(game) then previous else nil
		end

		outside.Visible = false -- stop blocking the game while the panel animates out
		Motion.to(scrim, theme.motion.close, { BackgroundTransparency = 1 })
		Motion.to(panelScale, theme.motion.close, { Scale = 0.96 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, function()
			-- Reopened in the meantime? Then leave it visible.
			if generation == mine then
				holder.Visible = false
				scrim.Visible = false
			end
		end)

		if props.onClose then
			props.onClose()
		end
	end

	local connections = {
		outside.Activated:Connect(close),
		-- A controller picked up while the window is open still needs a selection.
		InputMode.observe(function(mode)
			if opened and mode == "gamepad" then
				local selected = GuiService.SelectedObject
				if not selected or not selected:IsDescendantOf(holder) then
					selectInside()
				end
			end
		end),
	}

	api = {
		body = body,
		open = open,
		close = close,
		isOpen = function(): boolean
			return opened
		end,
		setDefaultSelection = function(target: GuiObject?)
			defaultSelection = target
		end,
		destroy = function()
			close()
			for _, connection in connections do
				connection:Disconnect()
			end
			closeButton.destroy()
			holder:Destroy()
			scrim:Destroy()
		end,
	}

	return api
end

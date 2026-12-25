--!strict
-- A transparent hit area with a visual face inside, so the face can squash
-- without the target shrinking under the player's finger.

local SoundService = game:GetService("SoundService")

local Create = require(script.Parent.Create)
local Motion = require(script.Parent.Motion)
local Theme = require(script.Parent.Theme)

export type Variant = "primary" | "secondary" | "danger"

export type Props = {
	theme: Theme.Theme,
	onActivated: () -> (),
	text: string?,
	icon: string?, -- rbxassetid of a white-on-transparent image
	variant: Variant?,
	name: string?,
	size: UDim2?,
	position: UDim2?,
	anchorPoint: Vector2?,
	layoutOrder: number?,
	parent: Instance?,
}

export type Button = {
	instance: TextButton,
	setText: (text: string) -> (),
	setEnabled: (enabled: boolean) -> (),
	setBusy: (busy: boolean) -> (),
	destroy: () -> (),
}

local sounds: { [string]: Sound } = {}

local function playSound(id: string)
	local sound = sounds[id]
	if not sound then
		local created: Sound = Create("Sound", { Name = "UIKitSound", SoundId = id, Parent = SoundService })
		sounds[id] = created
		sound = created
	end
	SoundService:PlayLocalSound(sound :: Sound)
end

return function(props: Props): Button
	local theme = props.theme
	local variant: Variant = props.variant or "secondary"

	local fill = theme.color.surfaceRaised
	local ink = theme.color.text
	if variant == "primary" then
		fill, ink = theme.color.accent, theme.color.onAccent
	elseif variant == "danger" then
		fill, ink = theme.color.danger, theme.color.onAccent
	end

	local button: TextButton = Create("TextButton", {
		Name = props.name or "Button",
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Text = "",
		Size = props.size or UDim2.fromOffset(160, theme.size.control),
		Position = props.position or UDim2.new(),
		AnchorPoint = props.anchorPoint or Vector2.zero,
		LayoutOrder = props.layoutOrder or 0,
		-- An empty frame hides the default selection box; the ring below replaces it.
		SelectionImageObject = Create("Frame", { BackgroundTransparency = 1, BorderSizePixel = 0 }),
	})
	Create("UISizeConstraint", { MinSize = Vector2.new(theme.size.touch, theme.size.touch), Parent = button })

	local face: Frame = Create("Frame", {
		Name = "Face",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = fill,
		BorderSizePixel = 0,
		Parent = button,
	})
	Create("UICorner", { CornerRadius = UDim.new(0, theme.radius.control), Parent = face })
	local faceScale: UIScale = Create("UIScale", { Parent = face })
	local ring: UIStroke = Create("UIStroke", {
		Color = theme.color.text,
		Thickness = theme.stroke.focus,
		Transparency = 1,
		Parent = face,
	})

	local content: Frame = Create("Frame", {
		Name = "Content",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Parent = face,
	})
	Create("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, theme.space.s),
		Parent = content,
	})

	local icon: ImageLabel? = nil
	if props.icon then
		icon = Create("ImageLabel", {
			Name = "Icon",
			BackgroundTransparency = 1,
			Image = props.icon,
			ImageColor3 = ink,
			ScaleType = Enum.ScaleType.Fit,
			Size = UDim2.fromOffset(24, 24),
			LayoutOrder = 1,
			Parent = content,
		})
	end

	local label: TextLabel = Create("TextLabel", {
		Name = "Label",
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(0, 1),
		FontFace = theme.font.strong,
		TextSize = theme.text.body,
		TextColor3 = ink,
		Text = props.text or "",
		Visible = (props.text or "") ~= "",
		LayoutOrder = 2,
		Parent = content,
	})

	local enabled = true
	local busy = false
	local running = false
	local focused = false
	local destroyed = false

	local function render()
		if destroyed then
			return
		end

		local state = button.GuiState
		local color = fill
		local scale = 1
		local duration = theme.motion.release

		if not enabled then
			color = theme.color.surface:Lerp(theme.color.surfaceRaised, 0.5)
		elseif busy or running then
			color = fill:Lerp(theme.color.surface, 0.35)
		elseif state == Enum.GuiState.Press then
			color = fill:Lerp(Color3.new(0, 0, 0), 0.16)
			scale = 0.95
			duration = theme.motion.press
		elseif state == Enum.GuiState.Hover or focused then
			color = fill:Lerp(Color3.new(1, 1, 1), 0.1)
			scale = 1.03
			duration = theme.motion.hover
		end

		if Motion.reduced() then
			scale = 1
		end

		Motion.to(face, duration, { BackgroundColor3 = color })
		Motion.to(faceScale, duration, { Scale = scale })

		local textColor = if enabled then ink else theme.color.textMuted
		label.TextColor3 = textColor
		if icon then
			icon.ImageColor3 = textColor
		end
		ring.Transparency = if focused then 0 else 1
	end

	local connections = {
		button:GetPropertyChangedSignal("GuiState"):Connect(render),
		button.SelectionGained:Connect(function()
			focused = true
			render()
		end),
		button.SelectionLost:Connect(function()
			focused = false
			render()
		end),
		button.Activated:Connect(function()
			-- `running` stops a second press while a yielding handler is still working.
			if not enabled or busy or running then
				return
			end
			running = true
			render()
			if theme.sound.press then
				playSound(theme.sound.press)
			end
			local ok, message = pcall(props.onActivated)
			running = false
			render()
			if not ok then
				warn(`Button "{button.Name}" handler failed: {message}`)
			end
		end),
	}

	render()
	button.Parent = props.parent

	return {
		instance = button,
		setText = function(text: string)
			label.Text = text
			label.Visible = text ~= ""
		end,
		setEnabled = function(value: boolean)
			enabled = value
			render()
		end,
		setBusy = function(value: boolean)
			busy = value
			render()
		end,
		destroy = function()
			destroyed = true
			for _, connection in connections do
				connection:Disconnect()
			end
			button:Destroy()
		end,
	}
end

--!strict
-- Short messages, bottom center, above the hotbar. At most three; repeats merge.
-- Color is only a hint: the words must say what happened.

local Create = require(script.Parent.Create)
local Layers = require(script.Parent.Layers)
local Motion = require(script.Parent.Motion)
local Theme = require(script.Parent.Theme)

export type Kind = "info" | "positive" | "warning" | "danger"

export type Toasts = {
	push: (text: string, kind: Kind?) -> (),
	destroy: () -> (),
}

type Entry = { text: string, count: number, token: number, label: TextLabel }

local MAX_VISIBLE = 3

return function(theme: Theme.Theme, layers: Layers.Layers): Toasts
	local stack: Frame = Create("Frame", {
		Name = "Toasts",
		AnchorPoint = Vector2.new(0.5, 1),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Position = UDim2.new(0.5, 0, 1, -96),
		Size = UDim2.new(1, -theme.space.xl * 2, 0, 0),
		Parent = layers.toast,
	})
	Create("UIListLayout", {
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, theme.space.s),
		Parent = stack,
	})

	local colors: { [string]: Color3 } = {
		info = theme.color.text,
		positive = theme.color.positive,
		warning = theme.color.warning,
		danger = theme.color.danger,
	}

	local entries: { Entry } = {}
	local order = 0

	local function remove(entry: Entry)
		local index = table.find(entries, entry)
		if not index then
			return
		end
		table.remove(entries, index)
		Motion.to(entry.label, 0.15, { BackgroundTransparency = 1, TextTransparency = 1 }, nil, nil, function()
			entry.label:Destroy()
		end)
	end

	local function schedule(entry: Entry)
		entry.token += 1
		local token = entry.token
		task.delay(math.clamp(1.5 + #entry.text * 0.05, 2, 6), function()
			if entry.token == token then
				remove(entry)
			end
		end)
	end

	local function push(text: string, kind: Kind?)
		for _, entry in entries do
			if entry.text == text then
				entry.count += 1
				entry.label.Text = `{entry.text}  x{entry.count}`
				schedule(entry)
				return
			end
		end

		while #entries >= MAX_VISIBLE do
			remove(entries[1])
		end

		order += 1
		local label: TextLabel = Create("TextLabel", {
			Name = "Toast",
			AutomaticSize = Enum.AutomaticSize.XY,
			BackgroundColor3 = theme.color.surface,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			FontFace = theme.font.strong,
			TextSize = theme.text.body,
			TextColor3 = colors[kind or "info"],
			TextTransparency = 1,
			TextWrapped = true,
			Text = text,
			LayoutOrder = order,
		})
		Create("UISizeConstraint", { MaxSize = Vector2.new(420, 200), Parent = label })
		Create("UICorner", { CornerRadius = UDim.new(0, theme.radius.control), Parent = label })
		Create("UIPadding", {
			PaddingTop = UDim.new(0, theme.space.s),
			PaddingBottom = UDim.new(0, theme.space.s),
			PaddingLeft = UDim.new(0, theme.space.l),
			PaddingRight = UDim.new(0, theme.space.l),
			Parent = label,
		})
		label.Parent = stack

		local entry: Entry = { text = text, count = 1, token = 0, label = label }
		table.insert(entries, entry)
		Motion.to(label, 0.2, { BackgroundTransparency = 0, TextTransparency = 0 })
		schedule(entry)
	end

	return {
		push = push,
		destroy = function()
			table.clear(entries)
			stack:Destroy()
		end,
	}
end

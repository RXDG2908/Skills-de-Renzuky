--!strict
-- Design tokens: the only place the kit keeps colors, fonts, sizes and durations.
--
-- `greybox` is grayscale on purpose, for blocking out layout. Shipping it
-- unchanged is slop (SL-12). Build the game's theme with Theme.define and be
-- able to say where each color came from.

export type Theme = {
	color: {
		surface: Color3,
		surfaceRaised: Color3,
		line: Color3,
		text: Color3,
		textMuted: Color3,
		accent: Color3,
		onAccent: Color3,
		positive: Color3,
		warning: Color3,
		danger: Color3,
		scrim: Color3,
	},
	font: { display: Font, body: Font, strong: Font },
	text: { caption: number, body: number, title: number, display: number },
	space: { xs: number, s: number, m: number, l: number, xl: number },
	radius: { control: number, panel: number },
	stroke: { thin: number, focus: number },
	size: { touch: number, control: number, header: number },
	motion: { press: number, release: number, hover: number, open: number, close: number },
	sound: { press: string?, open: string? },
	scrimTransparency: number,
}

local Theme = {}

local function base(): Theme
	return {
		color = {
			surface = Color3.fromRGB(38, 38, 40),
			surfaceRaised = Color3.fromRGB(60, 60, 64),
			line = Color3.fromRGB(96, 96, 102),
			text = Color3.fromRGB(242, 242, 242),
			textMuted = Color3.fromRGB(178, 178, 182),
			accent = Color3.fromRGB(224, 224, 224),
			onAccent = Color3.fromRGB(24, 24, 26),
			positive = Color3.fromRGB(126, 204, 136),
			warning = Color3.fromRGB(232, 196, 92),
			danger = Color3.fromRGB(230, 112, 104),
			scrim = Color3.fromRGB(0, 0, 0),
		},
		font = {
			display = Font.fromName("BuilderSans", Enum.FontWeight.ExtraBold),
			body = Font.fromName("BuilderSans", Enum.FontWeight.Medium),
			strong = Font.fromName("BuilderSans", Enum.FontWeight.Bold),
		},
		text = { caption = 15, body = 18, title = 24, display = 40 },
		space = { xs = 4, s = 8, m = 12, l = 16, xl = 24 },
		radius = { control = 6, panel = 8 },
		stroke = { thin = 1, focus = 3 },
		-- Design pixels. Layers can scale phones down to 0.85, and 52 * 0.85 is still 44.
		size = { touch = 52, control = 52, header = 60 },
		motion = { press = 0.07, release = 0.14, hover = 0.1, open = 0.2, close = 0.14 },
		sound = { press = nil, open = nil },
		scrimTransparency = 0.45,
	}
end

-- Overrides merge one level deep: Theme.define({ color = { accent = ... } })
function Theme.define(overrides: { [string]: any }?): Theme
	local theme: any = base()
	if overrides then
		for group, value in overrides do
			if type(value) == "table" and type(theme[group]) == "table" then
				for key, entry in value :: { [string]: any } do
					theme[group][key] = entry
				end
			else
				theme[group] = value
			end
		end
	end
	return theme
end

Theme.greybox = Theme.define()

return Theme

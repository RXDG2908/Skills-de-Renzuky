# UI kit

Small, framework-free Luau modules that already follow the skill's rules. Use them when a project has no UI kit of its own.

**Status:** written against the current engine reference but **not yet run in Studio**. Playtest before relying on it.

## Install

Create a Folder named `UIKit` in `ReplicatedStorage` and add each file below as a `ModuleScript` with the same name (without `.luau`).

| Module | Does |
|---|---|
| `Theme` | All colors, fonts, sizes and durations |
| `Create` | Instance builder that assigns `Parent` last |
| `Layers` | ScreenGuis with safe areas, order and one scaled root each |
| `Motion` | Tweens that respect Reduce Motion; number roll-up |
| `InputMode` | Mouse, touch or gamepad, with change events |
| `Button` | Press, hover, focus, disabled and busy states; double-press guard |
| `Window` | One modal at a time; scrim, B to close, gamepad selection trap and restore |
| `Toast` | Bottom-center messages that merge repeats |
| `Format` | `1.2K` (truncated, never rounded up), `1,234,567`, `1:05` |

## Use

```luau
local UIKit = game:GetService("ReplicatedStorage"):WaitForChild("UIKit")
local Button = require(UIKit.Button)
local Layers = require(UIKit.Layers)
local Theme = require(UIKit.Theme)
local Window = require(UIKit.Window)

local theme = Theme.define({
	color = { accent = Color3.fromRGB(232, 120, 40) }, -- say where it comes from
})
local layers = Layers.mount(game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui"))

local shop = Window({ theme = theme, layers = layers, title = "Shop" })

Button({
	theme = theme,
	text = "Shop",
	variant = "primary",
	anchorPoint = Vector2.new(0, 0.5),
	position = UDim2.new(0, 16, 0.5, 0),
	parent = layers.hud,
	onActivated = shop.open,
})
```

A full client and server example is in [`examples/shop-demo`](https://github.com/isaiahagi/roblox-ui-skill/tree/main/examples/shop-demo).

## Greybox

`Theme.greybox` is grayscale on purpose. It is for blocking out layout. A game that ships it has not done gate 1.

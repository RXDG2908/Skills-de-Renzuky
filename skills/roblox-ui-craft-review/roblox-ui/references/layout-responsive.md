# Layout and responsive behavior

Responsive Roblox UI is not "use Scale everywhere". It is keeping the game visible and the controls usable across screens, safe areas and inputs.

## The screen is not empty

| Region | Owner |
|---|---|
| Top bar | Roblox buttons; the free space is `GuiService.TopbarInset` |
| Top right | Default player list on desktop |
| Top left | Chat window |
| Bottom center | Backpack hotbar |
| Bottom left (touch) | Thumbstick; with the dynamic thumbstick, much of the lower left |
| Bottom right (touch) | Jump button, plus tool and context buttons |
| Edges | Notches, rounded corners, TV overscan |

Hide a default CoreGui only when you replace what it does:

```luau
game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
```

The default jump button is roughly 70 px on screens whose short side is 500 or less and 120 px on larger ones. Do not hardcode that: read the real button under `PlayerGui.TouchGui` at runtime if you arrange around it.

## ScreenGui setup

```luau
local gui = Instance.new("ScreenGui")
gui.Name = "HUD"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
gui.DisplayOrder = 10
gui.Parent = playerGui
```

| `ScreenInsets` | Use for |
|---|---|
| `CoreUISafeInsets` (default) | Anything the player reads or taps |
| `DeviceSafeInsets` | Content that may sit under the Roblox top bar but not under a notch |
| `TopbarSafeInsets` | Buttons placed inside the free top bar strip |
| `None` | Full-bleed backgrounds, scrims and vignettes only |

Use the same inset mode on guis whose elements must line up; mixing them offsets elements by about the top bar height.

Suggested `DisplayOrder`: HUD 10, scrim 20, windows 30, toasts 40, loading screen 100.

## Sizing strategy

**One scaled root per ScreenGui.** The root is `1/s` of the screen and carries `UIScale = s`, so it covers exactly the screen while everything inside is authored in design pixels. See [../assets/kit/Layers.luau](../assets/kit/Layers.luau).

```luau
root.Size = UDim2.fromScale(1 / s, 1 / s)
uiScale.Scale = s
```

Inside the root:

- offsets for sizes, padding and gaps (they scale with the root);
- scale for anchoring to edges and centers;
- `AnchorPoint` matching the side you position from. A bottom-right button uses `AnchorPoint (1, 1)`, `Position UDim2.new(1, -16, 1, -16)`.

Pure Scale sizing distorts across aspect ratios. Pure Offset without a scaled root breaks across resolutions.

**Windows** fill what is available up to a design maximum, and their content scrolls:

```luau
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.new(1, -24, 1, -24)

local limit = Instance.new("UISizeConstraint")
limit.MaxSize = Vector2.new(720, 460)
limit.Parent = panel
```

## Layout objects

| Need | Use | Watch for |
|---|---|---|
| Row or column | `UIListLayout` | Set `SortOrder = LayoutOrder`; name order puts `Row10` before `Row2` |
| "Label grows, button stays" | `UIListLayout` with `UIFlexItem` | Flex needs a bounded parent on that axis |
| Wrapping chips | `UIListLayout.Wraps` | |
| Item grid | `UIGridLayout` | Compute cell size from the container width to get N columns |
| Stat table | `UITableLayout` | |
| Pages or tabs | `UIPageLayout` | |
| Content-sized box | `AutomaticSize` | Do not give children Scale size on the same axis |
| Long content | `ScrollingFrame` | `AutomaticCanvasSize = Y`, `CanvasSize = UDim2.new()`, padding so focus rings are not clipped |

A layout object overrides `Position`. To animate an item inside one, animate a child of it, or a `UIScale`.

## Device classes

Check at least these:

| Class | Sizes to check | Composition |
|---|---|---|
| Phone landscape | 844x390, 667x375 | Two thumb zones, one column per window, few HUD items |
| Phone portrait (if allowed) | 390x844 | Stack; actions at the bottom |
| Tablet | 1180x820, 1024x768 | Desktop composition with touch-sized controls |
| Desktop | 1366x768, 1920x1080 | Compact; do not stretch menus across the screen |
| Wide | 2560x1080 | Cap window widths; keep HUD from drifting to unreachable corners |
| TV | 1920x1080 viewed far away | About 10% larger, wider edge margins, gamepad only |

**A phone is not a small desktop.** Drop columns, move secondary information into a window, move actions to the thumbs, remove decoration, make the primary action bigger. If you do not want portrait, set `StarterGui.ScreenOrientation` instead of shipping a broken portrait layout.

Guard against startup: `Camera.ViewportSize` can be 1x1 for a moment. Recompute when it changes.

## HUD zones (landscape phone)

```text
+----------------------------------------------------------+
| [roblox]     objective / timer (short)       currency    |
|                                                          |
| menu                                                     |
| entries              KEEP CLEAR                tracker   |
| (3 to 5)            (center third)                       |
|                                                          |
|  thumbstick        health / hotbar        actions  jump  |
+----------------------------------------------------------+
```

Budgets: persistent HUD covers 15% of the screen or less, nothing persistent in the center third, 5 persistent buttons or fewer.

Show things when they matter. A health bar can appear when damaged; an objective can collapse after a few seconds.

## Before calling layout done

- Every size in the table above: nothing clipped, overlapped or off-screen.
- Longest realistic strings: a 20-character display name, a 9-digit balance, a translation about 40% longer.
- Zero items, one item, 200 items.
- Window open while the character dies and respawns.
- Rotate or resize while a window is open.

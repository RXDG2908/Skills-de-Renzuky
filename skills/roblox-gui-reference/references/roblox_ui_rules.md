# Building Roblox UI that scales and works

Sources: the Roblox UI docs (create.roblox.com/docs/ui, position-and-size, styling, list-flex-layouts, mobile input,
console guidelines, device simulator), Roblox's `rbx-device-simulator-lua` MCP skill, and the community
`roblox-gui` skills (TabooHarmony/roblox-brain, sentinelcore/roblox-skills).

## ScreenGui setup
- One ScreenGui per screen or layer, a direct child of StarterGui: `ResetOnSpawn = false`, `ZIndexBehavior = Sibling`,
  `ScreenInsets = CoreUISafeInsets` for anything interactive (`None` only for backgrounds, vignettes and flashes),
  a deliberate `DisplayOrder`, and `IgnoreGuiInset = false` unless it's a full-screen background.
- Name everything after the spec (`Window`, `Header`, `Close`, and so on). Paths in the spec are the contract the checks use.

## Sizing and position
- Outer containers: `Size` in **Scale**, `AnchorPoint` matching where they are pinned (centered windows use 0.5,0.5 at 0.5,0.5),
  plus `UIAspectRatioConstraint` when the shape must hold, and `UISizeConstraint` for minimum and maximum sizes.
- Inside containers, use **layouts** (`UIListLayout` with `Padding` and `SortOrder = LayoutOrder`, `UIGridLayout`, flex via
  `UIListLayout.HorizontalFlex` and `UIFlexItem`) plus `UIPadding`. Don't hand-place repeated children.
- Offsets are fine for fixed internal padding and stroke widths. Pixel-sized top-level frames don't adapt to screen size.
- `UIScale` for whole-window scaling on big screens or console. Keep tap targets at least 44x44 px on the smallest phone.
- `ScrollingFrame`: `AutomaticCanvasSize` on the scroll axis, `CanvasSize = 0`, a layout inside, `ScrollBarThickness` about 6.
- Grids: `UIGridLayout.CellSize` in Scale, plus a `UIAspectRatioConstraint` in the grid for square cells. Fewer columns on phone.

## Text
- Pick one policy per label: a fixed `TextSize` in a big enough box; `TextScaled` **with** `UITextSizeConstraint`
  (MinTextSize about 12 on phones, MaxTextSize for desktop); or `AutomaticSize`. `TextWrapped` with `TextTruncate.AtEnd`
  for names that might be long.
- Use `FontFace` (`Font.new("rbxasset://fonts/families/FredokaOne.json", Enum.FontWeight.Bold)`) to match the mockup font.
- Readability over the game: a background panel, or `UIStroke` (Contextual, 1.5–3 px, dark, about 0.3 transparency).
  Contrast at least 4.5:1.
- Never enable `RichText` on player-entered text. Filter player text on the server (`TextService:FilterStringAsync`).

## Matching a mockup's look natively
- Rounded rectangles: `UICorner` (Scale radius keeps the shape consistent across sizes). Borders: `UIStroke` (Border mode).
- Gradients: `UIGradient` (`Color` ColorSequence, `Rotation`, `Transparency`). Use it for glossy buttons and header bars.
- Shadows: an ImageLabel with a soft shadow image (9-slice) behind the element at ZIndex - 1, offset a few px,
  `ImageTransparency` about 0.5.
- Ornate frames: an image with `ScaleType = Slice` and `SliceCenter` set to the plain center, so it scales without stretching corners.
- Icons: an ImageLabel with `ScaleType = Fit` and a `UIAspectRatioConstraint` of 1.
- Whole-window fades: a `CanvasGroup` with `GroupTransparency` (it clips children, so keep strokes inside).

## Input, states, gamepad
- Buttons: `Activated` (works for mouse, touch and gamepad). Hover, press and disabled states follow `states.png`
  (tween Size, Color or UIStroke, about 0.1 s). Disabled means `Active = false`, `AutoButtonColor = false`, and the dimmed look.
- Gamepad: when a window opens, set `GuiService.SelectedObject` to its first control; put `SelectionGroup = true` on the
  window and use `SelectionBehavior*` `Stop` at its edges; on close, restore the previous selection or clear it; give the
  selected state a visible look (`SelectionImageObject` or a stroke). Back (B) closes one layer at a time.
- Mobile: no buttons in the lower-left quarter (thumbstick) or the bottom-right corner (jump). Respect the top bar
  (`GuiService:GetGuiInset()`, `TopbarInset`).
- Console: keep interactive elements inside a 5% TV-safe margin, use bigger text (about 18 px minimum at 1080p),
  and check `GuiService.ViewportDisplaySize`. Disable chat for console.

## Behavior and authority
- The client asks, the server decides: RemoteEvents/RemoteFunctions with server-side validation of price, ownership,
  cooldowns and rate limits. The UI shows server-confirmed state, with a pending state while waiting and a bounded timeout.
- Debounce buttons that send requests. Never grant currency or items because a LocalScript button ran.
- Every connection, tween and generated row belongs to the screen and is cleaned up when it closes. The reopen leak test proves it.
- Loading screens are a LocalScript in ReplicatedFirst, with `ContentProvider:PreloadAsync` on a bounded critical set and a timeout.

## Deprecated, don't use
`TweenPosition`/`TweenSize` (use TweenService), `GuiObject.Transparency` (use separate Background and Text transparency),
`Draggable` (use `UIDragDetector`), `FontSize` (use TextSize), `BackgroundColor` (use BackgroundColor3),
`GuiService:IsTenFootInterface()` (use `ViewportDisplaySize` and `PreferredInput`).

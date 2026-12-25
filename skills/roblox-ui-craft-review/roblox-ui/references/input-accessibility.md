# Input and accessibility

## Know the input

`UserInputService.PreferredInput` says what the player is using now (`KeyboardAndMouse`, `Touch`, `Gamepad`, `MicroGamepad`). It changes during play, so listen for it:

```luau
local UserInputService = game:GetService("UserInputService")

local function refreshPrompts()
	local input = UserInputService.PreferredInput
	-- update hint text and glyphs here
end

UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(refreshPrompts)
refreshPrompts()
```

Do not decide "this is a phone" from `TouchEnabled`; touch laptops have it too.

Hints must match the input: "Click", "Tap" or the button glyph. For glyphs use `UserInputService:GetImageForKeyCode`, or `InputActionLabel` if the game uses the Input Action System.

Press with `GuiButton.Activated`. It fires for mouse, touch and gamepad.

## Touch

- Targets at least 44x44 px, 56 or more for primary and combat actions, 8 px apart.
- The visual can be smaller than the hit area. Make the button transparent and larger, with the face inside.
- Put frequent actions within thumb reach: lower corners and sides, around the jump button, never over the thumbstick area.
- No information behind hover. No drag-only or long-press-only action without a visible alternative.
- Destructive or paid actions never sit next to a rapidly tapped button.
- A `TextBox` opens the on-screen keyboard, which can cover the field: check `OnScreenKeyboardVisible` and move the field up.

## Gamepad

| Rule | How |
|---|---|
| Opening a window selects something inside it | `GuiService.SelectedObject = firstButton` |
| Selection cannot leave an open window | `panel.SelectionGroup = true`, then `SelectionBehaviorUp/Down/Left/Right = Enum.SelectionBehavior.Stop` |
| B closes | Bind `Enum.KeyCode.ButtonB` while open, unbind on close |
| Closing restores selection | Remember the previous `SelectedObject` |
| LB and RB switch tabs | Bind `ButtonL1`, `ButtonR1` while the tabbed window is open |
| Focus is obvious | Your own ring or scale, driven by `SelectionGained` and `SelectionLost` |
| Order is predictable | Layout order, `SelectionOrder`, or `NextSelection*` where the engine guesses wrong |
| Nothing is mouse-only | No drag-only sliders; D-pad adjusts values |

Only bind while it is needed, and return `Enum.ContextActionResult.Pass` for input you did not use. `ProximityPrompt` uses `ButtonX` by default, so do not take it for something else. Do not build on `Escape`; Roblox uses it for its own menu.

## Keyboard

- Number keys for hotbar slots, one memorable letter per major window, shown in the UI only when keyboard is the preferred input.
- Do not fire shortcuts while a `TextBox` has focus (`UserInputService:GetFocusedTextBox()`, or the `gameProcessed` argument).

## Accessibility

Roblox exposes player settings. Honor them.

| Setting | Property | What to do |
|---|---|---|
| Reduce Motion | `GuiService.ReducedMotionEnabled` | Remove sliding, scaling, spinning, parallax and shake. Keep fades and color changes |
| Text Size | `GuiService.PreferredTextSize` | Prefer wrapped or `AutomaticSize` text so it can grow; `TextScaled` ignores the setting |
| Background Transparency | `GuiService.PreferredTransparency` | Multiply your background transparency by it, so backings turn opaque as it approaches 0 |

```luau
frame.BackgroundTransparency = baseTransparency * GuiService.PreferredTransparency
```

Also:

- Contrast 4.5:1 for text, 3:1 for large text and icons.
- Never color alone.
- No more than 3 flashes per second; avoid large full-screen flashes.
- Information carried by sound also appears on screen.
- Give players time: no important message that vanishes in under 2 seconds, no purchase or trade decided by a short timer you invented.

## Localization

- No text baked into images.
- Allow about 40% expansion; wrap or scale with bounds.
- Build sentences with format keys, not by concatenating fragments.
- Keep `AutoLocalize` on for static text; turn it off for player names.

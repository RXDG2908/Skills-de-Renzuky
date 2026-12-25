# Components

For each: what it is made of, what it must do, and how it usually goes wrong. Build each once and reuse it.

## Button

- **Parts:** transparent hit area, face, optional icon, label, focus ring.
- **States:** idle, hover, pressed, focused, disabled, busy.
- **Rules:** `Activated`; ignores repeat presses while its action runs; hit area at least 44 px; label is a verb.
- **Variants:** primary (one per screen), secondary, danger. Not twelve.
- **Fails:** scaling the hit area so it shrinks from under the finger; `AutoButtonColor` left on beside a custom press; label wrapping to two lines.

## Icon button

- Square hit area, icon centered at 55 to 65% of the face.
- Needs a text label unless the icon is universal (close, settings, back).
- **Fails:** mystery icons.

## Close button

- Same place in every window (top right), same look, 44 px or more.
- B on gamepad does the same thing.
- **Fails:** tiny, low contrast, delayed or hidden.

## Window

- **Parts:** scrim, panel, title bar, close, body, optional footer with the primary action.
- **Rules:** one open at a time; fits any screen with a maximum size; body scrolls; scrim tap closes unless data would be lost; clicks inside never fall through; gamepad selection trapped inside; selection restored on close.
- **Fails:** two windows stacked; HUD clickable through it; opens off-screen on phones.

## Confirm dialog

- Use only for irreversible or costly actions.
- Title names the action ("Sell 3 pets?"); buttons repeat the verb ("Sell", "Keep"), never "Yes / No".
- Safe choice is the default selection.
- **Fails:** confirming trivial things until players stop reading.

## Toggle

- Shows state by position **and** word or icon, not color alone.
- Whole row is tappable.

## Slider

- Large thumb hit area; tap on the track jumps; D-pad steps; value shown as a number.
- Consider `UIDragDetector` for dragging.

## Tabs

- 5 or fewer. Selected tab visibly connects to its content.
- LB and RB switch. Keep each tab's scroll position.
- **Fails:** tabs that look like buttons that do something else.

## Toast

- Short message, bottom center, above the hotbar, never over a window title or the center.
- At most 3; identical messages merge with a count; duration grows with length (about 2 to 6 s).
- Never the only place important information appears.

## Tooltip

- Extra detail only. Opens on hover **and** selection; on touch, on tap or in a detail panel.
- Stays inside the screen.

## Currency counter

- Icon, value, optional "+" to open the shop.
- Abbreviates with truncation; rolls up on gain; floating "+N" once, merged during rapid gains.
- Value comes from replicated server state.

## Progress, health and cooldown

- **Bar:** fill is a child whose `Size.X.Scale` is the fraction, clamped 0 to 1. For rounded bars, clip with a `CanvasGroup` or keep the radius smaller than the smallest visible fill.
- **Health:** number or segments for exact values; damage ghost; low-health state not by color alone.
- **Cooldown:** darkened wipe or fill plus remaining seconds; the button visibly ready again.

## Hotbar

- Slot numbers only for keyboard users; selected slot raised or ringed; counts bottom right; stays out of the thumb zones on touch.

## Inventory

- **Slot:** image, count, rarity marker (color and shape), equipped mark, locked state.
- Grid sized to fit whole columns; scroll vertically; filter and sort when over about 30 items; detail panel beside (desktop) or over (phone) the grid.
- Virtualize or page above a few hundred items.
- **Fails:** `ViewportFrame` in every slot; equip button far from the selected item.

## Shop item

- Image, name, what you get, price from `GetProductInfoAsync` or server config, state (buy, owned, equipped, locked, not enough).
- Highlight at most one offer, with a true reason.
- **Fails:** every card marked "BEST VALUE"; price text hardcoded.

## Quest tracker

- Current objective, progress as `3/10`, collapses when idle, one line per objective, 3 at most.

## Leaderboard and scoreboard

- Rank, avatar, name, value in right-aligned columns; the local player always visible and marked; top 3 distinct.
- Sort once per update, not per frame.

## Timer

- Fixed-width layout so digits do not jitter; warning state under a threshold with a word or pulse, not color alone.

## Interaction prompt

- Prefer `ProximityPrompt`. For a custom look set `Style = Enum.ProximityPromptStyle.Custom` and keep hold progress, input glyph, touch tap and gamepad working.

## Badge

- A count or dot for new, actionable things. Clears when seen.

## Text input

- Visible placeholder, character limit shown, clear submit and cancel, filtered on the server before others see it.

## Damage numbers and world popups

- Pool them. Cap how many are alive. Offset randomly so they do not stack.

## Loading screen

- `ReplicatedFirst`; real progress or honest activity; skip option if load is optional; never traps the player.

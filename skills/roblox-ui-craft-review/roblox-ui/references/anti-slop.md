# Anti-slop catalog

**Slop** is UI that came from habit instead of from the game. Models drift toward the average of web UI: dark navy cards, 12 to 16 px corners, an indigo accent, centered headings, three equal boxes. Roblox games are not web dashboards. The cure is specificity: every choice should be traceable to *this* game.

Each entry has an ID. `scripts/slop-lint.mjs` and `scripts/audit-ui.luau` report the same IDs. **Caught by** says what finds it: `lint`, `audit` or `eye` (only you).

## Visual and layout

### SL-01 Default gradient
- **Tell:** purple to blue, pink to purple, indigo glow.
- **Why:** the most recognizable AI default. It comes from no game.
- **Instead:** a flat palette color, or two shades of one material (lighter top, darker bottom) when the art direction has volume.
- **Caught by:** lint

### SL-02 Emoji as icon
- **Tell:** `"🔥 Streak"`, `"💎 250"`, `"⚔️"`, `"✅"`, `"★"` inside a TextLabel.
- **Why:** renders differently per platform, cannot be tinted or outlined, ignores the art style.
- **Instead:** one icon set of uploaded images, or no icon. A clear word beats a bad icon.
- **Caught by:** lint, audit

### SL-03 Card soup
- **Tell:** every group is a rounded panel; panels inside panels inside a window.
- **Why:** when everything is boxed, boxes stop meaning anything.
- **Instead:** separate with space, alignment, a heading or one divider. Use a surface only when something can be picked up, tapped or dismissed.
- **Caught by:** eye

### SL-04 Pill everything
- **Tell:** `UICorner.CornerRadius = UDim.new(1, 0)` on rectangles; every button a capsule.
- **Why:** flattens every control into the same soft blob.
- **Instead:** pick a shape language and 2 radius values. Full round only for true circles and, if the language calls for it, tiny chips.
- **Caught by:** lint

### SL-05 Stroke on everything
- **Tell:** `UIStroke` on the panel, the cards, the buttons and the text.
- **Why:** outlines compete; hierarchy disappears; thin strokes shimmer on small screens.
- **Instead:** stroke for one job at a time: readability over the world, focus, or an outlined art style applied consistently with at most 2 weights.
- **Caught by:** lint, audit

### SL-06 Effect stacking
- **Tell:** gradient + stroke + shadow + glow + transparency on one surface.
- **Why:** noise that reads as "generated".
- **Instead:** at most 2 effects per surface, from one depth system (see [visual-system.md](visual-system.md#depth)).
- **Caught by:** eye

### SL-07 Fake glass
- **Tell:** see-through panels plus `BlurEffect` behind every menu.
- **Why:** muddy contrast over a moving world, and a cost on weak devices.
- **Instead:** an opaque or near-opaque surface and a flat scrim. Blur only as a deliberate, rare moment.
- **Caught by:** lint

### SL-08 Neon "gamer" outlines
- **Tell:** glowing cyan or magenta borders on a game whose world has no neon.
- **Instead:** take light and material cues from the world.
- **Caught by:** eye

### SL-09 Color sprawl
- **Tell:** a new `Color3.fromRGB` for every element; five accents; rainbow buttons.
- **Why:** color stops signalling anything.
- **Instead:** tokens in one theme module. One accent. Semantic colors only for their meaning.
- **Caught by:** lint

### SL-10 Web dashboard layout
- **Tell:** centered hero title, subtitle, three equal cards; a left sidebar of text links; stat tiles in a game menu.
- **Instead:** lay out for play: what the player came to do, biggest and nearest the thumb.
- **Caught by:** eye

### SL-11 Placeholder content
- **Tell:** `"Label"`, `"Button"`, `"Title Here"`, lorem ipsum, `"Item 1"`, fake numbers left in.
- **Instead:** real data or a designed empty state.
- **Caught by:** lint, audit

### SL-12 Untouched defaults
- **Tell:** Studio grey `163,162,165`, SourceSans or Legacy font, 1 px default border, `AutoButtonColor` flash, instances named `Frame`.
- **Also:** shipping the kit's `Theme.greybox` values as the final look.
- **Instead:** set every visible property from the theme, and name instances for what they are.
- **Caught by:** lint, audit

### SL-13 Type soup
- **Tell:** 6 or more sizes, 3 or more families, everything bold, paragraphs in capitals.
- **Instead:** a type scale of at most 5 sizes and 2 families. Emphasis works only when most text is not emphasized.
- **Caught by:** lint, audit

### SL-14 Uncontrolled TextScaled
- **Tell:** `TextScaled = true` everywhere, so sibling buttons have different text sizes and long names become unreadable.
- **Instead:** fixed `TextSize` under a scaled root. When text must fit, scale it with bounds:

```luau
label.TextScaled = true
local bounds = Instance.new("UITextSizeConstraint")
bounds.MinTextSize = 14
bounds.MaxTextSize = 22
bounds.Parent = label
```

- **Caught by:** lint, audit

### SL-15 Button wall
- **Tell:** 8 to 14 equal square buttons down both sides (Shop, VIP, Pets, Codes, Rewards, Spin, Group...).
- **Why:** nothing is findable and the game is a small window in the middle.
- **Instead:** 3 to 5 persistent entries ranked by use; the rest inside a menu, or surfaced by context in the world.
- **Caught by:** audit, eye

### SL-16 Oversized empty window
- **Tell:** a full-screen panel holding one row of content.
- **Instead:** size the window to its content, with a maximum.
- **Caught by:** eye

### SL-17 Center clutter
- **Tell:** persistent HUD, banners or "tips" in the middle of the screen.
- **Instead:** the center belongs to the game. Use it only for short, important moments.
- **Caught by:** audit, eye

### SL-18 Mixed icons
- **Tell:** outline, filled, 3D and clip-art icons together; stretched or blurry images.
- **Instead:** one family, one angle, one outline weight, `ScaleType = Fit`.
- **Caught by:** eye

### SL-19 Meaningless decoration
- **Tell:** accent stripes, corner brackets, sparkles, dividers and particles that mark nothing.
- **Instead:** apply the Delete test. Keep one signature detail and use it consistently.
- **Caught by:** eye

### SL-20 Always-on motion
- **Tell:** looping pulse, bounce, shimmer or spin on many elements (`TweenInfo` with `RepeatCount = -1`).
- **Why:** motion is the strongest attention signal; ten of them cancel out.
- **Instead:** at most one idle loop on screen, for the one thing the player should do now.
- **Caught by:** lint

### SL-21 Badge spam
- **Tell:** red dots and "NEW!" tags on most buttons, never clearing.
- **Instead:** a badge means something new and actionable, and clears when seen.
- **Caught by:** eye

### SL-22 Dark patterns
- **Tell:** countdowns that reset, "only 3 left" with infinite stock, invented discounts, a close button that is tiny, delayed or disguised, a purchase prompt on an accidental tap during play.
- **Why:** it deceives players, many of them children, and risks the experience.
- **Instead:** show only real scarcity and real prices. Closing is always easy.
- **Caught by:** lint (hint), eye

### SL-23 Hardcoded Robux price
- **Tell:** `Text = "R$ 99"`.
- **Why:** prices change, and the price a given player pays can differ (discounts, regional pricing).
- **Instead:** `MarketplaceService:GetProductInfoAsync(id, infoType).PriceInRobux`, with a loading and a failed state.
- **Caught by:** lint

### SL-24 Inconsistent controls
- **Tell:** each window has a different close button, back behavior, tab style or confirm order.
- **Instead:** one of each, from one module.
- **Caught by:** eye

### SL-25 Shrunken desktop
- **Tell:** the phone shows the desktop layout at 0.4 scale; fixed `UDim2.fromOffset(900, 600)` windows.
- **Instead:** design the phone first: fewer columns, scrolling, thumb-reachable actions.
- **Caught by:** lint, audit, eye

### SL-26 Hover-only information
- **Tell:** stats, prices or labels that appear only on mouse hover.
- **Instead:** show it, or open it on tap or select.
- **Caught by:** eye

### SL-27 Color-only meaning
- **Tell:** rarity, team or state told apart by hue alone.
- **Instead:** add a word, icon, shape or pattern.
- **Caught by:** eye

### SL-28 Missing states
- **Tell:** blank panel while loading or when empty; "Buy" still showing on owned items; no feedback on failure.
- **Instead:** design loading, empty, error, disabled, owned, equipped and not-enough-currency.
- **Caught by:** eye

### SL-29 Text lost on the world
- **Tell:** thin white text over sky, snow or lava.
- **Instead:** a backing, a stroke or a shadow, checked against the brightest and darkest places in the map.
- **Caught by:** eye

### SL-30 Gradient or rainbow text
- **Tell:** every title in a gradient; each word a different `RichText` color.
- **Instead:** solid text. Save one treatment for the one headline that earns it.
- **Caught by:** eye

### SL-31 No primary action
- **Tell:** all buttons share size, color and weight.
- **Instead:** one primary per screen; secondary quieter; destructive distinct and out of the way.
- **Caught by:** eye

### SL-32 AI microcopy
- **Tell:** "Unlock your potential!", "Welcome back, adventurer!", "Oops! Something went wrong", "Seamlessly manage your items".
- **Instead:** short words a player uses. Buttons are verbs ("Equip", "Rebirth"). Errors say what happened and what to do ("Need 250 more coins").
- **Caught by:** lint (hint), eye

## Code

| ID | Slop | Do instead | Caught by |
|---|---|---|---|
| CL-01 | `MouseButton1Click` as the way to press | `GuiButton.Activated`, which covers mouse, touch and gamepad | lint |
| CL-02 | `wait`, `spawn`, `delay` | `task.wait`, `task.spawn`, `task.delay` | lint |
| CL-03 | `RenderStepped` or `Heartbeat` rewriting text every frame | Update when the value changes | lint |
| CL-04 | `while true do` polling to refresh UI | `GetPropertyChangedSignal`, `AttributeChanged`, `.Changed` | lint |
| CL-05 | Connecting again each time a window opens | Connect once when built; disconnect when destroyed | eye |
| CL-06 | Client sends price, amount or reward | Client sends intent (item id); server looks up everything else | lint |
| CL-07 | Showing one player's typed text to others unfiltered | `TextService:FilterStringAsync` on the server, or TextChatService | eye |
| CL-08 | Player text inside `RichText` unescaped | Escape `& < > " '`, or turn RichText off | lint |
| CL-09 | `ScreenGui` rebuilt on every respawn | `ResetOnSpawn = false`, or accept the reset on purpose | lint, audit |
| CL-10 | One 900-line LocalScript | One module per component or screen | lint |
| CL-11 | `TweenPosition`, `TweenSize` | `TweenService`, which can be cancelled and eased properly | lint |
| CL-12 | `Instance.new("Frame", parent)` | Set properties first, `Parent` last | lint |
| CL-13 | Ignoring `GuiService.ReducedMotionEnabled` | Remove movement, keep fades | eye |

## Process

| ID | Slop | Do instead |
|---|---|---|
| PL-01 | Rebuilding from scratch to show work was done | Fix and upgrade what exists |
| PL-02 | Renaming or moving instances without searching references | Search first, then change callers too |
| PL-03 | Adding features, currencies or buttons nobody asked for | Build what was asked; list ideas separately |
| PL-04 | "Fully responsive and tested" without testing | Say exactly what ran and what did not |
| PL-05 | Skipping the brief and improvising a style | Write the brief, even a short one |
| PL-06 | Deciding by adjective ("make it modern") | Decide by evidence: material, shape, color source |
| PL-07 | Changing balance or gameplay during a UI task | Stay in scope; report what you noticed |
| PL-08 | Delivering a "redesign" that is worse | Compare before and after; revert what lost |

## Reflex replacements

| When you reach for | Do this |
|---|---|
| A rounded card | Spacing and alignment first |
| A gradient | One flat color from the palette |
| A glow | Contrast |
| An emoji | An image from the icon set, or a word |
| Another button on the HUD | A place inside an existing menu |
| A bigger title | A shorter title |
| An idle animation | Stillness, then motion on change |
| `TextScaled` | A type scale under a scaled root |
| A new color | An existing token |

## Suppressing a finding

A deliberate exception needs a reason. A suppression without one is ignored and reported.

```luau
corner.CornerRadius = UDim.new(1, 0) -- slop-ignore SL-04: avatar headshot is a true circle
```

`slop-ignore` covers its own line and the next one. `-- slop-ignore-file SL-09: this is the palette module` covers a whole file.

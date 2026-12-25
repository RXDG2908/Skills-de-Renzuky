# roblox-gui-reference

A [Claude Code](https://claude.com/claude-code) skill for **reference-exact Roblox game UI**: menus, HUDs, shops,
inventories, dialogs and loading screens, built in Roblox Studio through the Roblox Studio MCP. Claude doesn't invent
the look. It works from mockups, measures every element against them, keeps fixing until the UI matches, and verifies
it on phone, tablet, desktop and console before delivery.

## What it does

1. **Reference gate.** Each screen needs a desktop mockup (1920x1080), a landscape-phone mockup, and a sheet showing
   each button in its normal, hover, pressed, disabled and controller-selected looks. A portrait mockup is also required
   if the game allows portrait.
   - It generates missing mockups with Gemini (Nano Banana 3) in your Chrome.
   - **If no generator is available, it stops and asks you for them.**
2. **Spec.** It puts a measuring grid over each mockup and records every element's position, color, text, font and behavior.
3. **Region-by-region build.** After each region:
   - `compare` gives the edge error per element with a fix hint ("move UP by 0.012");
   - an overlay image shows the mockup boxes (green) against the built boxes (magenta);
   - a Studio screenshot is compared by eye.

   It keeps fixing until nothing differs, on desktop and then on phone.
4. **Restart rule.** It rebuilds a region, or the whole screen, when fixing stops making progress.
5. **Final verification.** A device matrix (smallest phone, phone, tablet, 1080p desktop, console, plus portrait if needed) checks:
   - off-screen and clipped elements, overlaps, unclear ZIndex order;
   - text overflow, text too small, leftover placeholder text, contrast;
   - empty, failed or stretched images;
   - touch targets under 44 px, thumbstick and jump zones, safe area and top bar, TV-safe edges;
   - controller reachability, pixel-sized layouts, ScreenGui settings.

   Then it clicks every button in Play mode and checks the console.

## Requirements

- Roblox Studio with the Roblox Studio MCP connected to Claude Code.
- Python 3 with `Pillow` and `numpy` (for `overlay_layout.py`).
- Optional, to generate mockups: Gemini web (Nano Banana 3) in Chrome, signed in to Gemini.

## Install

```bash
git clone https://github.com/V1yn1/roblox-gui-reference ~/.claude/skills/roblox-gui-reference
```

Restart Claude Code. Then ask in normal words, for example *"make a shop menu for my Roblox game"*, or start a message with
`/roblox-gui-reference`.

## Files

| file | purpose |
|---|---|
| `SKILL.md` | the workflow Claude follows |
| `scripts/GuiTools.luau` | installs a helper ModuleScript into `CoreGui`, which is never saved into your place: `tree`, `rects`, `compare`, `verify`, `matrix`, `setDevice`, `stop` |
| `scripts/overlay_layout.py` | measuring grid, spec-vs-build overlay, screenshot diff |
| `references/` | mockup prompts, spec template, Roblox UI build rules |

The Studio helper uses `StudioDeviceSimulatorService` for the device matrix. It always resets the viewport afterwards
and removes the temporary reference-size devices it creates.

## Status

Verification, the device matrix and the comparison were tested in Roblox Studio with a test GUI full of planted bugs.
Mockup generation, image upload and the Play-mode click tests follow documented MCP tool behavior but haven't been
run end to end yet.

## Credits

The build rules draw on the Roblox UI documentation, Roblox's `rbx-device-simulator-lua` MCP skill, and the
community `roblox-gui` skills from [TabooHarmony/roblox-brain](https://github.com/TabooHarmony/roblox-brain) and
[sentinelcore/roblox-skills](https://github.com/sentinelcore/roblox-skills).

## License

MIT

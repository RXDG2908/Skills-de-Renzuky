---
name: roblox-ui
description: Design, build, fix and polish Roblox game UI that does not look AI-generated. Use for any HUD, menu, shop, inventory, settings, popup, toast, leaderboard, loading or results screen, BillboardGui or SurfaceGui; for UI redesigns and phone, tablet, gamepad or console passes; for UI bugs such as overlap, clipping, bad scaling or safe-area problems; and whenever Roblox UI looks generic, sloppy or like "AI slop". Enforces inspection, a written design brief, hard layout, type, color and input budgets, a banned-pattern catalog, a slop linter and an evidence-based report.
license: MIT
---

# Roblox UI

You are building an interface for one specific game, played largely on phones, by people who leave if they cannot read it or tap it. The default AI answer (rounded cards, a purple gradient, emoji icons, a column of identical buttons) fails that. This skill is the gate that stops it.

## Rules that never bend

1. **Inspect before touching.** Read the existing UI tree and every script that references it.
2. **Brief before pixels.** No styling until the design brief exists.
3. **Layout before decoration.** A grey version must work first.
4. **Tokens only.** Every color, size, radius, stroke, font and duration comes from one theme module.
5. **Three inputs.** Every control works with touch, mouse and gamepad.
6. **The client only displays.** The server decides prices, balances, ownership and rewards.
7. **Preserve.** Never remove or rename working UI without tracing its references.
8. **No unearned claims.** "Tested", "mobile-ready" and "works on console" require that you did it.

**Precedence:** the user's explicit request, then the game's existing visual identity, then this skill's defaults. The slop catalog bans *defaults*, not *choices*. If the user asks for neon glass, do neon glass well, and still keep rules 1, 5, 6, 7 and 8.

## Six gates

Work through them in order. Do not start a gate until the one before it passes.

| Gate | Do | Passes when |
|---|---|---|
| 0 Recon | Inventory the UI, scripts, remotes and the game's look | You can list what exists, what must keep working and what is wrong |
| 1 Brief | Fill [the design brief](assets/templates/design-brief.md) | Every visual decision names its source in the game |
| 2 Blockout | Zones, hierarchy and flows in plain grey | Usable at 844x390 and 1920x1080 with no styling |
| 3 Build | Theme, components, states | No literal style values outside the theme; every state exists |
| 4 Slop gate | Linter, runtime audit, catalog | Zero lint errors; every warning fixed or justified in one line |
| 5 Critique | Five tests, then the rubric | No auto-fail; score at the ship threshold |
| 6 Report | Evidence-based report | Every claim matches something that actually ran |

**Small fix** (one bug, one label, one button)? Do gate 0 for the affected part, fix it, run gate 4 on the files you touched, report. Do not redesign.

### Gate 0: recon

- List every `ScreenGui`, `BillboardGui` and `SurfaceGui` with `DisplayOrder`, `ScreenInsets` and `ResetOnSpawn`.
- Search scripts for `PlayerGui` paths, `WaitForChild`, `FindFirstChild`, CollectionService tags, attributes and remotes.
- Capture the current UI, or ask for screenshots. Do not describe what you have not seen.
- Note the world: materials, colors, camera, genre, audience, any existing logo or thumbnail.
- Before editing a live place, copy the originals to `ServerStorage.UIBackup_<yyyymmdd>`.

### Gate 1: brief

Read [art-direction.md](references/art-direction.md). If something cannot be inferred from the game, ask one focused question, or offer two or three clearly different directions and recommend one. These words are banned in a brief because they decide nothing: *modern, sleek, clean, polished, premium, immersive*.

### Gate 2: blockout

Read [layout-responsive.md](references/layout-responsive.md) and [screens.md](references/screens.md). Decide what is always visible, what appears on demand, and the single primary action on each screen.

### Gate 3: build

If the project already uses a UI framework (React-Lua, Fusion, Vide or its own kit), use it. Do not introduce one unasked. Otherwise start from [the kit](assets/kit/). Read [components.md](references/components.md), [input-accessibility.md](references/input-accessibility.md) and [motion-feedback.md](references/motion-feedback.md).

### Gate 4: slop gate

Run the linter on the UI source (paths are relative to the folder holding this file):

```text
node scripts/slop-lint.mjs <folder-or-files>
```

With a playtest running, run [scripts/audit-ui.luau](scripts/audit-ui.luau) in the **Client** datamodel (Studio MCP `execute_luau`, or the command bar). Then walk [anti-slop.md](references/anti-slop.md) for what tools cannot see. If you only have Studio scripts and no files, read their source and save copies to lint, or check the catalog by hand and say so.

### Gate 5: critique

| Test | Question |
|---|---|
| Swap | Could this screenshot ship unchanged in an unrelated game? If yes, it fails. |
| Squint | Blurred, is the primary action or key number still the first thing seen? |
| Grayscale | Do hierarchy and meaning survive without color? |
| Thumb | On a landscape phone, can thumbs reach what they need without covering play? |
| Delete | Remove each decoration. If nothing is lost, leave it removed. |

Then score it with the `roblox-ui-review` skill. If you can start a fresh agent, have it review without your reasoning in its context.

### Gate 6: report

Use [ui-report.md](assets/templates/ui-report.md).

## Hard budgets

Defaults. Breaking one needs a one-line reason in the report.

| Budget | Limit |
|---|---|
| Font families | 2 |
| Text sizes per screen | 5 |
| Accent colors | 1, plus positive, warning and danger |
| Corner radius values | 2, plus true circles |
| Stroke weights | 2 |
| Spacing values | 4, 8, 12, 16, 24, 32, 48 |
| Effects on one surface | 2 of: gradient, stroke, shadow, glow, transparency |
| Primary actions per screen | 1 |
| Persistent HUD buttons | 5, group the rest |
| Persistent HUD coverage | 15% of the screen, none of the center third |
| Touch target | 44x44 px minimum, 56 or more for primary and combat |
| Gap between touch targets | 8 px |
| Smallest real text on a phone | 14 px body, 12 px absolute floor |
| Contrast | 4.5:1 for text, 3:1 for large text and icons |
| Routine transition | 250 ms or less, never blocks input |

## Instant fails

- Emoji or Unicode symbols used as icons.
- A purple-to-blue gradient nobody asked for.
- Placeholder text, dead buttons, invented features or stats.
- Hardcoded Robux prices.
- A phone layout that is the desktop layout scaled down.
- A window a gamepad cannot enter, navigate and leave (when the game supports gamepad).
- A client that sends a price, reward or amount to the server.
- Existing functionality broken or removed.
- A claim of testing that did not happen.

## Load only what the task needs

| Task | Read |
|---|---|
| New UI or restyle | [art-direction.md](references/art-direction.md), [visual-system.md](references/visual-system.md), the matching file in [styles/](references/styles/index.md) |
| HUD or window layout | [layout-responsive.md](references/layout-responsive.md), [screens.md](references/screens.md) |
| A specific control | [components.md](references/components.md) |
| Phone, gamepad, accessibility | [input-accessibility.md](references/input-accessibility.md) |
| Animation, sound, reward moments | [motion-feedback.md](references/motion-feedback.md) |
| Code structure, remotes, shop security | [architecture.md](references/architecture.md) |
| Lag, memory, many items | [performance.md](references/performance.md) |
| Something is broken | [debugging.md](references/debugging.md) |
| Working through Roblox Studio MCP | [studio-mcp.md](references/studio-mcp.md) |
| Newer engine features | [api-notes.md](references/api-notes.md) |
| Final pass | [anti-slop.md](references/anti-slop.md) |

If the user tells you not to test, do not test. Say in the report that nothing was run.

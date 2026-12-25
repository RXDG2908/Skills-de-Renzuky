---
name: roblox-gui-reference
description: Reference-exact Roblox game UI (ScreenGui menus, HUDs, shops, inventories, dialogs, popups, loading screens) built in Roblox Studio through the Roblox Studio MCP. Use whenever the user asks to make, design, build, recreate, restyle or fix a GUI or UI in Roblox. It requires reference mockups (desktop, phone, and a component-state sheet), generated with Gemini (Nano Banana 3) in the owner's Chrome, or supplied by the user. If no generator is available and references are missing, it stops and asks. It measures every element against the reference and keeps fixing until the UI matches, restarts when fixing stalls, and verifies the UI on phone, tablet, desktop and console (off-screen, overlap, clipping, text overflow and size, contrast, touch targets, safe areas, images, gamepad, behavior) before delivery.
---

# Roblox GUI, reference-exact

The goal is a UI that looks like the reference mockup down to the small details, works on every device, and
actually functions. You keep working until it matches and verifies, or until the user tells you to stop.

`SKILL_DIR` = the folder this SKILL.md is in (normally `~/.claude/skills/roblox-gui-reference`). Scripts are in
`SKILL_DIR/scripts`.

## Rules you never break

1. **No reference, no building.** You never invent the look. The required reference images (Phase 1) must exist first.
2. **No generator and missing references means STOP and ASK.** List exactly which mockups are missing. Continue
   with partial references only if the user says so in chat, and mark the missing ones "UNVERIFIED" in the report.
3. **Measure and compare every region you build** against the reference: numbers (`G.compare`, overlay) **and** by eye (`screen_capture` next to the mockup).
4. **Never stop while the UI differs from the reference.** Fix it. Never call a mismatch "close enough".
5. **Restart when fixing stalls** (see "Phase 5").
6. **Deliver only after Phase 6 passes.** Never claim a check passed unless you ran it and saw the output.
7. **It's the user's game.** Before modifying a place, confirm which Studio and place you're editing (`list_roblox_studios`).
   Don't touch existing UI you weren't asked to change. Don't save or publish (`save_place`) unless the user asks.

## Phase 0: Connect and look

1. Call `list_roblox_studios` and pick the instance. If several are open, or the name doesn't obviously match, ask the user.
2. **Install GuiTools** (once per Studio session): read `SKILL_DIR/scripts/GuiTools.luau` and send its whole text as
   the `code` of `execute_luau` (datamodel `Edit`). It installs `CoreGui._GuiTools`, which is never saved into the place.
   After that, every call is short:
   `local G = require(game:GetService("CoreGui")._GuiTools); return G.verify({root="StarterGui.ShopGui"})`.
   If the user has added `127.0.0.1` to Studio's Assistant HTTP allowlist, you can install with
   `python -m http.server 8765 --bind 127.0.0.1` from `SKILL_DIR/scripts` plus
   `loadstring(HttpService:GetAsync("http://127.0.0.1:8765/GuiTools.luau"))()` instead.
3. Read the existing UI with `G.tree("StarterGui")`. Follow the game's existing style (fonts, colors, corner radius,
   button style) unless the user asks for something new. Read `StarterGui.ScreenOrientation`: if it allows portrait,
   portrait becomes a required reference and test target.

## Phase 1: Reference gate (blocking)

Required references, per screen (saved in `<work>/refs/`):
| file | what |
|---|---|
| `desktop.png` | the full screen at **1920x1080** (16:9), as the player sees it over the game |
| `phone.png` | the same screen on a **landscape phone, about 844x390 (2.16:1)**, showing how it adapts (bigger touch targets, reflowed layout) |
| `states.png` | every interactive control in **normal / hover / pressed / disabled / gamepad-selected**, plus the screen's empty, loading and error states if it has them |
| `portrait.png` | only if the game allows portrait: the phone portrait layout |

**A. The user gave images.** Copy them into `refs/` and map each one to a file in the table. Generate only what's missing,
using the user's images as input so the style stays identical.

**B. Generate with Gemini.** Gemini web (Nano Banana 3) in the owner's Chrome is the only image generator in this
studio. Open `https://gemini.google.com/image` in a new Chrome tab (Claude in Chrome tools).
The owner is already signed in; never sign in, sign out or change account settings. One chat per mockup, driven from the
main session only, never from parallel subagents. Attach the earlier mockups as input so the style stays identical, ask
for one screen, and save it under the exact file name from the table (`desktop.png` first).
If Gemini is unavailable or reports a usage limit, stop and tell the owner which mockups are missing.

If Gemini can't produce them: **STOP** and ask the user for the missing mockups (name each file and say what it must show).

Prompts are in `references/mockup_prompts.md`. Generate `desktop.png` first, then the others **with desktop.png as input**.

**C. Validate.** Read every reference. All of them must show the same components, texts, icons, colors and fonts.
Text must be legible, and nothing physically impossible may appear (text baked inside 3D art, elements off-screen).
Regenerate any image that contradicts the others. Show the user the set and continue. They can interrupt.

## Phase 2: Spec (measure before building)

1. Run `python SKILL_DIR/scripts/overlay_layout.py grid --ref refs/desktop.png --out work/desktop_grid.png`
   (and the same for phone). Read the grid images and measure every element's edges as fractions 0..1.
2. Write `work/ui_spec.json` (template: `references/ui_spec_template.json`): instance paths and names, bbox per layout
   (desktop and phone), colors (hex), font, text, z-order, which elements are interactive and **what each one does**,
   states, and the asset list (icons and art that must be images).
3. Decide for each element: **native** (Frame + UICorner/UIStroke/UIGradient, TextLabel with a real font, which is
   crisp, localizable and cheap) or **image** (icons, ornate frames as 9-slice, illustrations). Never bake text into images.

## Phase 3: Assets

- Generate icons, buttons and frames with Gemini web (Nano Banana 3), one chat per asset, prompts in
  `references/mockup_prompts.md`. Attach the mockup or earlier assets as input images. Compare every asset with the
  mockup and regenerate any that differ.
- Upload with Roblox MCP `upload_image` (it takes http(s) URLs: a public image URL, or a local file served with
  `python -m http.server <port> --bind 127.0.0.1` from the asset folder). If upload fails, ask the user to upload through
  the Asset Manager and send the `rbxassetid://` ids. Record every id in the spec.
- After inserting an asset, `G.verify` reports any image that failed to load (moderated or not owned).

## Phase 4: Build region by region, comparing every piece

Build in Edit mode with `execute_luau`, inside a new ScreenGui under StarterGui (rules in `references/roblox_ui_rules.md`).
Work in chunks with `task.wait()` between them. Order: root containers, then regions (header, content, footer, side panels),
then components, then details (icons, strokes, gradients, shadows), then states.

After **each region**:
1. `G.setDevice({width=1920, height=1080})` so the viewport matches the desktop reference.
2. Numbers: `G.compare(<spec table>)` gives the edge error per element and a fix hint ("move UP by 0.012").
3. Picture: save `G.rects("<root>")` into `work/rects.json` with the Write tool, then run
   `python SKILL_DIR/scripts/overlay_layout.py overlay --ref refs/desktop.png --rects work/rects.json --spec work/ui_spec.json --out work/overlay.png`
   and Read the result. Every magenta box must sit on its green box.
4. By eye: `screen_capture`, then compare it with `refs/desktop.png` detail by detail: shapes, corner radius, stroke
   thickness, gradient direction, colors, font and weight, text, icon, spacing, alignment, shadow, z-order.
5. Write every difference into `work/log.md`, fix each one, and repeat until there are **zero** differences.

Then do the same on the phone reference: `G.setDevice({name="<phone>"})`, using the phone bboxes and `refs/phone.png`.
Make one responsive layout (Scale, AnchorPoint, constraints and layouts) wherever possible. Use a small LocalScript
layout controller (reading `ViewportSize` and `PreferredInput`) only where the phone mockup really reflows.
Finish every turn of work with `G.stop()` so Studio's viewport goes back to normal.

## Phase 5: Iterate, and restart when it stalls

Keep counters in `work/log.md`.
- **Rebuild a region from scratch** after 4 fix attempts that didn't remove its differences, or when its hierarchy has become
  patchwork (offsets fighting constraints, wrapper frames added only to nudge things).
- **Rebuild the whole screen from zero** when any of these is true: 3 full comparison rounds without the number of
  differences going down; the root structure is wrong (wrong containers or layouts, so fixing it means moving most elements);
  or more than 40% of the regions have already been rebuilt.
  Before you restart, delete the old ScreenGui (keep a copy in `ServerStorage` only if the user wants it) and write down what
  went wrong and how the new attempt will avoid it.

## Phase 6: Final verification (all must pass)

1. **Device matrix:** `G.matrix({root="StarterGui.<Gui>", orientations={"LandscapeLeft"} --[[add "Portrait" if supported]], required={...spec paths}, allowed_overlaps={...}})`.
   It checks the smallest screen, a phone, a tablet, a 1080p desktop and a console for:
   off-screen, clipped by parents, text overflow, text too small, placeholder text, contrast, empty or failed images,
   stretched images, touch targets under 44 px, thumbstick and jump zones, safe area and top bar, TV-safe edges,
   gamepad `Selectable`, pixel-sized top-level frames, overlaps, ambiguous ZIndex, missing or hidden required elements,
   and ScreenGui settings. Fix every FAIL. For every WARN, fix it or write down why it's fine.
   Remember that every state you render changes the layout: run the matrix with each state visible (popup open,
   empty list, long text).
2. **Reference match:** `G.compare` PASSES on desktop and on phone, and a `screen_capture` next to every mockup
   (`desktop`, `phone`, every state from `states.png`, and `portrait`) shows no differences.
3. **Behavior in Play mode:** `start_stop_play` on, then for every interactive element: `user_mouse_input`
   (wait 100–200 ms between move and click), `screen_capture`, and `get_console_output`. Each must do exactly what
   the spec says. Also check: open/close and back paths, the gamepad selection path, an empty list, a very long
   text, a slow server response, and a reopen leak test (descendant count unchanged after opening and closing 10 times).
   Purchases, currency and inventory must be validated on the server. The UI only requests.
   Stop play mode afterwards.
4. Re-run 1 to 3 after **any** fix. Then `G.stop()`.

## Delivery

Only when Phase 6 is fully green, tell the user:
- where the UI lives (ScreenGui path, LocalScripts, RemoteEvents);
- the `G.compare` results and the device-matrix verdict for each device;
- every WARN with its justification, and anything marked UNVERIFIED;
- the iterations and restarts it took;
- that **nothing is saved until they save or publish the place**.

## Reference files
- `references/mockup_prompts.md`: prompts for the desktop, phone and states mockups, plus Gemini asset prompts.
- `references/ui_spec_template.json`: spec format.
- `references/roblox_ui_rules.md`: how to build Roblox UI that scales and works (sizing, text, safe areas, input, gamepad, server authority).

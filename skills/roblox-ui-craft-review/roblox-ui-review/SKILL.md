---
name: roblox-ui-review
description: Adversarial review of Roblox UI that already exists or was just built. Use to audit, critique, grade or QA a Roblox HUD, menu, shop or any ScreenGui; to check for AI slop, phone, gamepad and safe-area problems; before calling UI work done; or when the user says the UI looks bad, generic or off. Produces a scored verdict with located findings and fixes, and does not edit unless asked.
license: MIT
---

# Roblox UI review

Review as someone who did not build it. Assume it is slop until the evidence says otherwise. Praise is not a finding.

## Rules

- Read-only unless the user asks for fixes.
- Every finding has: location (instance path or `file:line`), rule ID, what the player experiences, and a concrete fix.
- Separate what you **saw** (screenshot, tool output) from what you **inferred** from code.
- "Improve the hierarchy" is not a finding. "Claim and Close are the same size and color; make Claim primary" is.
- Do not report taste as a defect. Tie it to a player problem, a budget or the game's own style.

## Procedure

1. **Gather evidence.** Screenshots at a landscape phone and a desktop size, the instance tree, the UI source. State which you have and which you do not.
2. **Lint.** From this skill's folder, with the builder skill installed beside it:
   ```text
   node ../roblox-ui/scripts/slop-lint.mjs <folder-or-files>
   ```
3. **Runtime audit.** If a playtest is running, run `../roblox-ui/scripts/audit-ui.luau` in the Client datamodel.
4. **Check the instant fails** listed below.
5. **Run the five tests:** swap, squint, grayscale, thumb, delete.
6. **Walk the catalog** in `../roblox-ui/references/anti-slop.md`.
7. **Score** with [references/rubric.md](references/rubric.md).
8. **Report.**

## Instant fails

- Emoji or Unicode symbols as icons.
- An unrequested purple-to-blue default look.
- Placeholder text, dead buttons or invented features.
- Hardcoded Robux prices.
- Phone layout is the desktop layout scaled down, or essential content is off-screen.
- A gamepad user cannot enter, use and leave a window (when gamepad is supported).
- The client sends a price, reward or amount to the server.
- Something that worked before is broken or gone.
- A report claims testing that did not happen.

## Severity

| Level | Meaning |
|---|---|
| Blocker | The player cannot do something, is misled, or functionality broke |
| Major | Clearly hurts reading or use on a target device |
| Minor | Polish |

## Verdict

| Verdict | Requires |
|---|---|
| **SHIP** | No instant fail, no blocker, 80% or more, no category at 0, and screenshots were seen |
| **FIX FIRST** | Anything between |
| **REDO** | Under 55%, or the swap test fails on a default look |

Without screenshots, the visual categories cannot score above 1 and the verdict cannot be SHIP.

## Report format

```text
Verdict: FIX FIRST (23/36)
Evidence: desktop screenshot, lint, source. Not seen: phone, gamepad.

Blockers
1. [CL-06] ShopClient.luau:88 sends price to the server. An exploiter buys anything for 0.
   Fix: send the item id; look the price up in ServerScriptService.

Major
...

Minor
...

Keep
- What works and should survive the fixes (short, specific).

Fix order
1. ...
```

Rank by player harm. If there are many findings of one kind, report the pattern once with the count and three locations.

# Screen blueprints

Starting layouts, not templates. Each answers: what is this screen for, what is the primary action, what can be removed?

## HUD

Purpose: information needed **while playing**.

Ask of every element: does the player need it right now? If it matters once a minute, show it on change. If never during play, move it to a menu.

```text
[top bar]        round timer                       coins
[menu x3]
                       (clear)                     objective
(thumbstick)         health bar          [skill][skill] (jump)
```

## Shop

Purpose: understand an offer and buy it, or leave. Primary: Buy on the selected item.

```text
+ Shop ------------------------------------------- [X] +
| [Items] [Passes] [Coins]                    coins 1.2K |
| +----+ +----+ +----+ +----+   | selected item          |
| |    | |    | |    | |    |   | what it does           |
| +----+ +----+ +----+ +----+   | price                  |
| +----+ +----+ +----+          | [        BUY         ] |
+--------------------------------------------------------+
```

Phone: grid only; tapping an item opens its detail over the grid with Buy at the bottom.

States: loading prices, price failed (retry), owned, equipped, not enough (say how much more), purchase pending, purchase failed.

## Inventory

Purpose: find an item and use it. Primary: Equip.

Like the shop, with filters in place of categories and capacity (`42/60`) in the header. Empty state says how to get a first item.

## Settings

Purpose: change a preference and leave.

One column of rows: label left, control right. Group by Audio, Controls, Display. Apply immediately; no Save button unless a change is risky. Include music, effects, and any camera or shake option the game has.

## Round results

Purpose: what happened, what I earned, what is next.

```text
              WINNER headline
        avatar     avatar (large)     avatar
      my line: placing | score | +coins | +xp
              [ Play again ]   [ Lobby ]
```

Reveal in beats, skippable. The next action is selected for gamepad.

## Daily reward

7 slots in a row (wrap to 4+3 on phones). Today is large and claimable; past are checked; future are visible but quiet. One button. State when the next one unlocks, using server time.

## Lobby and matchmaking

Primary: Play. It is the biggest thing on screen and in a thumb zone. While queued: show elapsed time, players found and Cancel.

## Loading

Logo, one line of status, progress or activity. No tips carousel unless tips are real and short.

## Onboarding

- Teach by doing, one step at a time.
- Point at the real control; do not draw a picture of it.
- Dim everything else only when needed, and always allow skip.
- Never block movement for a paragraph.

## Menus in general

- Back always goes back one level.
- Depth of 2 at most.
- The game stays visible behind non-critical windows.

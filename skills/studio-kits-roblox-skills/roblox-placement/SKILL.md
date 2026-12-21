---
name: roblox-placement
description: Builds placement and building systems in Roblox, with snapping to a grid, turning, overlap checks, preview, saving and loading. Use when making furniture, tycoons, farms, bases or plots, or when placed items clip, sit half a cell off, overlap, or can be placed anywhere by cheaters.
---

# Placement

## Steps

1. Pick the cell size from the smallest item, and check that the plot is a whole number of cells.
2. Use `scripts/Grid.luau` on the server and the client, and `scripts/Ghost.luau` for the preview.
3. The client sends the item's name, the cell and the number of quarter turns. Never a position or a CFrame.
4. On the server, check in this order: is it their plot, do they own the item, does `grid:place` accept it. Take the item from their inventory only after that.
5. Save `grid:save()`, not CFrames. When loading, give back what `grid:load` returns, because items and plots change between updates.

## Traps

- A quarter turn swaps width and depth. Forgetting it puts 3 by 1 items half a cell off.
- `GetTouchingParts` and `Touched` are unreliable for overlaps. Keep your own list of taken cells.
- The pivot of a model is often not its middle. Place by the bounding box.
- An item that is being moved blocks itself, unless you leave it out of the check.
- The preview must not catch the mouse ray: turn off `CanQuery` on it.
- `number % 1 == 0` is false for NaN but a check like `x < 0` lets NaN through. Refuse anything that isn't a whole number.

## Done when

- A 3 by 1 item was placed in all four turns in a corner of the plot.
- The remote was called with wrong types, NaN, a cell outside the plot and an item the player doesn't own, and all were refused.
- A plot was saved, loaded in another spot on the map, and looked the same.

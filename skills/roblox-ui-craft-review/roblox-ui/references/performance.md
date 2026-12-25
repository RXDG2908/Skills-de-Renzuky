# UI performance

Measure before optimizing: MicroProfiler and the developer console on a weak phone, not on the development PC.

## Usual costs

| Cost | Cause | Fix |
|---|---|---|
| Script time every frame | Text or layout updates in `RenderStepped` | Update on change |
| Layout recalculation | Resizing items inside nested layouts and `AutomaticSize` | Animate `UIScale`; flatten nesting |
| Texture memory | Many or large `CanvasGroup`s, big images | Use `CanvasGroup` rarely and at fixed size |
| Rendering | Many `ViewportFrame`s | Pre-rendered images; viewports only for the selected item |
| Instance count | 500 inventory slots at once | Virtualize or page |
| Overdraw | Stacked full-screen transparent layers, blur | One scrim |
| World UI | Hundreds of `BillboardGui`s | `MaxDistance`, pooling, only near the player |
| Surfaces | Very high `PixelsPerStud` | Pick it for the viewing distance |

## CanvasGroup

It renders its children into a texture. Memory is capped by the client's quality level, and past the cap it **renders blank**. It needs the gui's `ZIndexBehavior` to be `Sibling`, always clips, and should keep a fixed size. Use it for a short group fade, not as a normal container.

## Long lists

Keep only the visible rows plus a margin, and reuse them:

1. Set `CanvasSize` from item count times row height.
2. On `CanvasPosition` change, compute the first visible index.
3. Reposition and rebind a pool of rows.

Do not use `UIListLayout` for a virtualized list.

## Updates

- Compare before assigning when a value arrives often.
- Coalesce rapid changes (coins ticking 60 times a second) into one visual update.
- Disconnect per-frame connections the moment the animation ends.
- Preload only what the first screen needs (`ContentProvider:PreloadAsync`); do not block the join on every image.

## Leaks

Open and close each window 20 times. Instance count and memory should return to where they started. Growth means a connection, tween target or clone is being kept.

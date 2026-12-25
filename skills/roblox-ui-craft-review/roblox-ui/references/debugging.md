# Debugging UI

Inspect before rebuilding. Fix the cause, not the symptom: adding offsets until one viewport looks right is not a fix.

## Symptom to cause

| Symptom | Likely cause | Fix |
|---|---|---|
| Elements off by about the top bar height | Mixed `IgnoreGuiInset` / `ScreenInsets` between guis | One inset mode for things that must align |
| UI duplicated after respawn | `ResetOnSpawn` true plus script rebuilding | `ResetOnSpawn = false`, build once |
| UI gone after respawn | Script held references to the destroyed copy | Same as above, or rebind on spawn |
| Button does nothing | Something above it sinks input; `Interactable` false; `ZIndex`; leftover tutorial blocker | Check `PlayerGui:GetGuiObjectsAtPosition`, `InputSink`, `Active` |
| Click fires twice or more | Connected again on every open | Connect once |
| Clicks pass through a window | Panel does not sink input | Invisible button behind panel content, or `InputSink = All` |
| Rows ordered 1, 10, 2 | `UIListLayout.SortOrder` is name order | `LayoutOrder` |
| Position tween ignored | A layout controls the position | Animate a child |
| `ZIndex` has no effect | `ZIndexBehavior.Sibling` compares within siblings only | Raise the right ancestor, or `DisplayOrder` between guis |
| Box grows forever or collapses | `AutomaticSize` with Scale-sized children on that axis | Offset sizes for children |
| Will not scroll | `CanvasSize` zero, or `AutomaticCanvasSize` with Scale content | `AutomaticCanvasSize = Y`, offset-sized rows |
| Grid cells vanish | `CellSize` with zero or relative height | Compute offset sizes from container width |
| Text tiny on phones | `TextScaled` in a small box, or root scale too low | `UITextSizeConstraint`, give it more room |
| Text clipped or `TextFits` false | Box too small for the longest string | Wrap, widen or allow scaling with bounds |
| Hollow outlined text after fading | `UIStroke` not faded | Fade the stroke too |
| Gradient muddies all children | Gradient on a `CanvasGroup` tints the whole group | Move it to a background frame |
| `CanvasGroup` blank | Texture memory cap, or `ZIndexBehavior` not `Sibling` | Remove or shrink it |
| Stroke on the wrong thing | `ApplyStrokeMode` on a text object | `Border` for the box, `Contextual` for the text |
| Window reopens then vanishes | Old tween's `Completed` hid it | Check `PlaybackState` |
| `ViewportFrame` empty | No `CurrentCamera`, or camera not looking at the model | Create and assign the camera on the client |
| `ViewportFrame` empty inside a world `BillboardGui` | Seen in Studio: it renders once the gui lives under `PlayerGui` | Parent the `BillboardGui` to `PlayerGui` and set `Adornee` |
| Image blank in the live game | Asset permission or moderation | Check the asset's owner against the experience owner |
| `TextBounds` stale | Read before layout ran | Wait for the property signal, or `GetTextBoundsAsync` |
| Layout wrong only at join | Viewport still 1x1 | Recompute on `ViewportSize` change |

## Audit pass

1. Run `scripts/audit-ui.luau` in a playtest.
2. Search for duplicate guis, duplicate connections and conflicting `Visible` writes.
3. List who writes each property that misbehaves; two writers is the usual bug.
4. Check Output for errors before and after.

## Preserve references

Before renaming or moving anything, search scripts for the name, `PlayerGui` paths, `WaitForChild`, `FindFirstChild`, tags, attributes and remotes.

## Upgrade order

1. Record what works and must keep working.
2. Fix structural bugs.
3. Fix responsiveness.
4. Fix hierarchy.
5. Apply the visual system.
6. Add motion.
7. Check inputs.
8. Check gameplay still works.

Do not decorate a broken layout.

# Motion and feedback

Players must know instantly that something is tappable and that the tap was accepted. Motion serves that. It is not decoration.

## Principles

1. Respond on press, not after the server answers.
2. Never block input while animating.
3. Closing is faster than opening.
4. One thing moves for attention at a time.
5. Motion shows where something came from or went.

## Timing

| Event | Duration | Easing |
|---|---|---|
| Press down | 60 to 90 ms | Quad Out |
| Release | 120 to 160 ms | Quad Out, or Back Out in a cartoon kit |
| Hover or focus | 80 to 120 ms | Quad Out |
| Window open | 180 to 250 ms | Quint Out, or Back Out |
| Window close | 120 to 160 ms | Quad In |
| Toast in / out | 200 / 150 ms | Quad Out / In |
| Number roll-up | 300 to 600 ms | Quad Out |
| Reward or result reveal | 1.2 s or less per beat, skippable | |

`Back`, `Elastic` and `Bounce` are seasoning for a game whose art is springy. They are not defaults.

## States

idle, hover, pressed, focused (gamepad), disabled, busy, success, error. A control needs the ones that can happen to it, and each must look different without relying on color alone.

## Tweens

A new tween on a property takes over from the old one, but the old tween still fires `Completed`. Always check how it ended, or a quick close and reopen hides the window you just opened:

```luau
tween.Completed:Once(function(state: Enum.PlaybackState)
	if state == Enum.PlaybackState.Completed then
		window.Visible = false
	end
end)
```

- Animate `UIScale` or an inner child, not the `Size` of an item inside a layout.
- When fading text, fade `UIStroke.Transparency` too, or hollow outlines remain.
- `CanvasGroup.GroupTransparency` fades a subtree as one image; read the cost in [performance.md](performance.md).
- Tween on state change. Do not drive routine UI from a per-frame loop.

## Reduced motion

When `GuiService.ReducedMotionEnabled` is true: set position, size, scale and rotation instantly; keep transparency and color fades; no shake, parallax or idle loops. [../assets/kit/Motion.luau](../assets/kit/Motion.luau) does this in one place.

## Sound

- Short, from one family. Press, confirm, error, open, reward.
- Play local UI sounds with `SoundService:PlayLocalSound`.
- No hover sound on touch.
- Slight random pitch on rapidly repeated sounds (coin ticks).
- Routine clicks are quiet; rare moments are louder.

## Haptics

`GuiButton.PressHapticEffect` and `HoverHapticEffect` take a `HapticEffect`. Use them for confirm and reward, not for every tap.

## Rewards and results

1. State the result.
2. Show the reward or winner.
3. Add effects and sound.
4. Reveal details.
5. Offer one clear next step.

Every beat can be skipped. A reward the player has seen 200 times gets the short version.

## Progress and waiting

- Real progress when you have it; an activity indicator when you do not. No fake bars.
- After about 8 seconds, say what is happening and offer a way out.
- On failure, say so and allow retry.
- A health or boss bar can leave a trailing "damage ghost" that drains after about 0.4 s, which shows how big the hit was.

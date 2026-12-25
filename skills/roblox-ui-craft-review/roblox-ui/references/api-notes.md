# Engine API notes

Checked against the official [creator-docs](https://github.com/Roblox/creator-docs) reference on 2026-12-02. Your training data may be older than these. If something here matters and behaves differently, check the [engine reference](https://create.roblox.com/docs/reference/engine) and trust it over this file.

## Screen and safe areas

- `ScreenGui.ScreenInsets`: `None`, `DeviceSafeInsets`, `CoreUISafeInsets` (default), `TopbarSafeInsets`.
- Setting `IgnoreGuiInset = true` moves a default gui from `CoreUISafeInsets` to `DeviceSafeInsets`.
- `ScreenGui.ClipToDeviceSafeArea` defaults to true and is ignored when `ScreenInsets` is `None`.
- `ScreenGui.SafeAreaCompatibility` defaults to `FullscreenExtension`; the docs recommend using `ScreenInsets` for new work.
- `GuiService.TopbarInset`: the unobstructed area of the top bar.
- `GuiService.ViewportDisplaySize`: `Small`, `Medium`, `Large`.

## Player preferences

- `UserInputService.PreferredInput`: `KeyboardAndMouse`, `Gamepad`, `Touch`, `MicroGamepad`.
- `GuiService.PreferredTextSize`: `Medium` (default), `Large`, `Larger`, `Largest`.
- `GuiService.PreferredTransparency`: 0 to 1; multiply background transparency by it.
- `GuiService.ReducedMotionEnabled`.

## Input behavior

- `GuiObject.InputSink`: `None`, `Activate` (default for buttons), `All`. A finer successor to `Active`.
- `GuiObject.Interactable`: false stops a button being pressed.
- `GuiObject.GuiState`: `Idle`, `Hover`, `Press`, `NonInteractable`.
- Input Action System: `InputContext`, `InputAction`, `InputBinding` (`InputBinding.UIButton` binds an on-screen button). `InputActionLabel` shows the right key or glyph for the current device.

## Look

- `UIStroke`: `BorderStrokePosition` (`Outer`, `Center`, `Inner`), `BorderOffset`, `StrokeSizingMode` (`FixedSize`, `ScaledSize`), `ZIndex` for stacked strokes.
- `UICorner`: per-corner `TopLeftRadius`, `TopRightRadius`, `BottomLeftRadius`, `BottomRightRadius`.
- `UIGradient`: `Type` (`Linear`, `Radial`, `Conical`, `Elliptical`), `Scale`, `TileMode` (`Clamp`, `Repeat`, `Mirror`).
- `UIShadow`: `BlurRadius`, `Color`, `Transparency`, `Offset`, `Spread`, `Inset`, `Mode` (`Shape`, `Text`), `ShowBehindParent`, `ZIndex`. It is in the reference docs, but we could **not confirm** that it is released to live experiences. Check release status before shipping UI that depends on it.

## Layout

- `UIListLayout`: `HorizontalFlex`, `VerticalFlex`, `ItemLineAlignment`, `Wraps`.
- `UIFlexItem`: `FlexMode` (`None`, `Grow`, `Shrink`, `Fill`, `Custom`), `GrowRatio`, `ShrinkRatio`.
- `UIDragDetector` for draggable sliders, items and windows.

## Styling

`StyleSheet`, `StyleRule`, `StyleLink`, `StyleDerive` and `StyleQuery` give CSS-like styling, with property transitions.

- Selectors: class (`TextButton`), tag (`.Primary`), name (`#Close`), state (`:Hover`), query (`@name`).
- Built-in queries include `@PreferredInputTouch`, `@PreferredInputGamepad`, `@ReducedMotionEnabledTrue`, `@PreferredTextSizeLargest` and `@ViewportDisplaySizeSmall`.

Use it when the project already does or the user wants it. The kit here sets properties directly so it works in any project.

## Commerce

- `MarketplaceService:GetProductInfoAsync(id, Enum.InfoType.Product)` or `Enum.InfoType.GamePass`.
- `PriceInRobux` can differ from `UserBasePriceInRobux` because of per-user discounts, so read the price on the client that will see it.

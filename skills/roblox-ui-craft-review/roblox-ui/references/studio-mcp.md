# Working through Roblox Studio MCP

Behavior of Studio and MCP servers changes. Treat these as things to watch for, and trust what you observe now.

## Before editing

- Confirm which Studio instance and place you are connected to.
- Inspect the tree and read the scripts. Search rather than dumping everything.
- Copy what you will change into `ServerStorage.UIBackup_<yyyymmdd>`.
- Stop a running playtest before editing sources.

## Looking

- Edit-mode captures may not show `ScreenGui` content. For layout, run a playtest or read `AbsoluteSize`, `AbsolutePosition`, `TextFits` and `TextBounds`.
- A dark or blank capture usually means the Studio window is minimized or covered. Ask the user to bring it forward. Do not describe a capture you could not see.
- When Studio is not rendering, `RenderStepped` does not fire, so render-bound UI looks broken when it is not.

## Interacting

- `require` from the command tool can return a **separate** module instance from the one the game scripts use, or be blocked. Drive the live UI with real input, attributes or a test BindableFunction.
- Take mouse coordinates from the target's `AbsolutePosition` plus half its size, then verify the click did something.
- Do not press `Escape` in a playtest; it opens the Roblox menu, which swallows later clicks.
- Device emulation can offset injected touch coordinates. Check the received input position.

## Checking

1. Playtest.
2. Run `scripts/audit-ui.luau` in the Client datamodel.
3. Read Output for errors and warnings.
4. Use the device emulator for phone and tablet sizes. Emulated gamepad input does not prove real controller navigation.
5. Respawn with windows open and closed.

## Reporting

- The user saves and publishes. Say that edits are in the open place only.
- List what you could not check: real phones, console, purchases, teleports, audio, multiplayer.

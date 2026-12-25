# Project rules snippet

Paste the block below into your game repository's `CLAUDE.md` (Claude Code) or `AGENTS.md` (Codex) so every session follows it. Fill in the bracketed lines.

```markdown
## UI rules

Use the `roblox-ui` skill for any interface work.

- Design brief: [path to the filled brief]
- Theme module: [path]. No colors, sizes, radii, fonts or durations outside it.
- UI components: [path]. Reuse them; do not make a second button.
- Platforms that matter: [phone / tablet / desktop / console]
- Never: emoji icons, default purple gradients, hardcoded Robux prices, client-decided rewards.
- Preserve existing instance names and remotes unless every reference is updated.
- Before saying done: run the slop linter on changed UI files and list what was not tested.
```

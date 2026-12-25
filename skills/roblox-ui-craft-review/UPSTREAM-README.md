# Roblox UI Skill

Skills for **Claude Code** and **Codex** that stop AI from making bad Roblox UI.

AI-built interfaces tend to look the same: rounded cards, a purple gradient, emoji icons, a column of identical buttons, and a phone layout that is the desktop one shrunk. A list of "please don't" does not fix that. This does it with gates, numbers and tools.

## What is in it

| Piece | What it does |
|---|---|
| [`roblox-ui`](skills/roblox-ui/SKILL.md) | The builder skill: six gates from inspection to evidence-based report, with hard budgets |
| [`roblox-ui-review`](skills/roblox-ui-review/SKILL.md) | The critic skill: instant fails, 12-category rubric, SHIP / FIX FIRST / REDO |
| [Anti-slop catalog](skills/roblox-ui/references/anti-slop.md) | 32 visual, 13 code and 8 process failures, each with an ID and a fix |
| [`slop-lint`](skills/roblox-ui/scripts/slop-lint.mjs) | Static linter for Luau UI, no dependencies |
| [`audit-ui.luau`](skills/roblox-ui/scripts/audit-ui.luau) | Measures live UI in Studio: touch targets, text size, overlap, coverage, fonts, strokes |
| [UI kit](skills/roblox-ui/assets/kit/README.md) | Button, window, toast, theme, scaling, motion and formatting modules in Luau |
| [Style guides](skills/roblox-ui/references/styles/index.md) | Eight genres, from simulator to horror |
| [`roblox-ui-critic`](agents/roblox-ui-critic.md) | Read-only Claude Code subagent that reviews with fresh eyes |

## Status

Version 0.2.0. The linter, runtime audit, UI kit, examples and installer are **new and have not been run yet**. Treat them as a first draft, and open an issue with what breaks.

## Install

### Claude Code, as a plugin

```text
/plugin marketplace add isaiahagi/roblox-ui-skill
/plugin install roblox-ui@roblox-ui-skill
```

### Installer (Claude Code or Codex)

Straight from GitHub:

```powershell
npx github:isaiahagi/roblox-ui-skill --claude
```

```powershell
npx github:isaiahagi/roblox-ui-skill --codex
```

```powershell
npx github:isaiahagi/roblox-ui-skill --all
```

Add `--project` to install into the current project instead of your home folder. An existing copy is moved to `skill-backups`, never deleted.

| Target | Skills go to |
|---|---|
| Claude Code | `~/.claude/skills/` (critic agent in `~/.claude/agents/`) |
| Codex | `~/.agents/skills/` |

### Claude web or desktop

```powershell
npx github:isaiahagi/roblox-ui-skill --claude-upload
```

This writes `roblox-ui.zip` and `roblox-ui-review.zip` to upload under Customize → Skills.

### By hand

Copy the folders in `skills/` into the skills folder above.

## Use

Claude Code:

```text
/roblox-ui Upgrade my lobby UI. Keep every button working.
```

```text
/roblox-ui-review Audit the shop. Don't edit anything.
```

Installed as a plugin, the names are `/roblox-ui:roblox-ui` and `/roblox-ui:roblox-ui-review`.

Codex:

```text
$roblox-ui Upgrade my lobby UI. Keep every button working.
```

Both also load on their own when a task matches. More in [examples/prompts.md](examples/prompts.md).

To make a game project always use it, paste [this snippet](skills/roblox-ui/assets/templates/project-rules.md) into its `CLAUDE.md` or `AGENTS.md`.

## The linter on its own

```powershell
node skills/roblox-ui/scripts/slop-lint.mjs path/to/your/ui
```

`--strict` fails on warnings, `--json` for tools, `--ignore=SL-09` to skip rules. Exceptions in code need a reason:

```luau
corner.CornerRadius = UDim.new(1, 0) -- slop-ignore SL-04: avatar headshot is a true circle
```

[before.client.luau](examples/slop-vs-fixed/before.client.luau) is deliberately full of findings.

## What makes it strict

- **Gates:** no styling before a design brief, no "done" before the linter and a critique.
- **Numbers:** 2 font families, 5 text sizes, 1 accent, 44 px targets, 15% HUD coverage.
- **Instant fails:** emoji icons, hardcoded Robux prices, client-priced purchases, claimed testing that never happened.
- **Honest scoring:** without screenshots, a review cannot return SHIP.

The catalog bans defaults, not choices. If you ask for neon glass, you get neon glass, built properly.

## Layout

```text
.claude-plugin/        plugin and marketplace manifests
agents/                Claude Code critic agent
skills/
  roblox-ui/           SKILL.md, references/, scripts/, assets/ (kit, templates), agents/openai.yaml
  roblox-ui-review/    SKILL.md, references/rubric.md, agents/openai.yaml
examples/              prompts, shop demo, slop before/after
bin/                   installer
```

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). The most useful reports are screenshots of slop this skill let through.

## License

MIT

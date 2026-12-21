# Roblox Game Feel

[View on skills.sh](https://skills.sh/guus6457/roblox-game-feel/roblox-game-feel) · [Quick start](#quick-start) · [Example review](#example-review) · [Read the skill](SKILL.md)

**Does a hit feel weak, a button feel slow, or a camera shake make aiming harder?** Roblox Game Feel helps AI coding agents review Luau code and suggest small, testable improvements to Roblox Studio projects. It covers combat feedback, UI animation, sound design, visual effects and reduced motion.

Use it with any [agent that supports skills](https://github.com/vercel-labs/skills/blob/main/docs/agents.md), share the instructions in an AI chat, or read [the design checklist](SKILL.md) yourself.

## Quick start

**Prefer to review the instructions first?** [Read the exact skill snapshot](https://github.com/guus6457/roblox-game-feel/blob/cc8019131f67ee97137ebf053e2707cc29c81e98/SKILL.md) and copy its contents into your assistant or save it as `SKILL.md` for [manual installation](#installation-options). This works without running a package installer.

The command below runs the [Skills CLI](https://github.com/vercel-labs/skills) and downloads the current version from this community-maintained repository. It can change as new commits are published. The skill itself is written guidance and requires no runtime downloads.

With [Node.js](https://nodejs.org/) 22.20 or newer installed, open a terminal in your project folder and run

```bash
npx skills add guus6457/roblox-game-feel
```

Choose your agent when prompted. The CLI installs the skill in the current project by default. Add `-g` to make it available across your projects.

### Use it in an AI chat

If your assistant doesn't support skill installation, attach [SKILL.md](SKILL.md) or paste its contents into the conversation. Include the relevant code or describe what happens in your game.

## Try it

With the skill installed or shared, try this prompt in your preferred assistant.

```text
Use the roblox-game-feel skill to review my landing feedback.
Players sometimes think they can jump again while still in the air.
Suggest the smallest change that clarifies contact.
Leave the movement physics alone.
```

### Example review

For the landing prompt above, a review might look like this.

> **What the player sees**
> The boots touch down in the animation while the character can still be airborne. A dust puff at that instant makes it look safe to jump again.
>
> **Smallest change**
> Trigger the dust puff and footstep when the movement controller confirms ground contact. If jumping has a separate cooldown, give jump readiness its own cue.
>
> **How to test it**
> Land on a moving platform, then walk off a ledge without jumping. Repeat with sound muted. Can you tell when your next jump will work?

## More prompts to try

| Goal | Prompt |
| --- | --- |
| Make a button feel responsive | Acknowledge a crafting tap immediately. Show success only when the server confirms it, and handle a rejected request. |
| Clarify combat | Help players distinguish a blocked hit from a miss while keeping the next target visible. |
| Fix camera drift | Trace what happens when the player respawns halfway through a camera shake. Check that the view resets. |
| Reduce motion | Keep the important cues in a reward reveal when camera motion and flashes are disabled. |

## Installation options

| Goal | Command |
| --- | --- |
| Preview the skill before installing | `npx skills add guus6457/roblox-game-feel --list` |
| Install for the current project | `npx skills add guus6457/roblox-game-feel` |
| Install across your projects | `npx skills add guus6457/roblox-game-feel -g` |

For a manual install, copy [SKILL.md](SKILL.md) into a folder named `roblox-game-feel` inside [your agent’s skills directory](https://github.com/vercel-labs/skills/blob/main/docs/agents.md).

## What's included

[SKILL.md](SKILL.md) contains the complete skill. It gives your agent written guidance for design and code review. Installing it adds no scripts or assets to your Roblox place and requires no Studio plugin.

## License

[MIT](LICENSE) © guus6457

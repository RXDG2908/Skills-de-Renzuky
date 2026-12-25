# roblox-r15-animator

A Claude Code skill for Roblox R15 animations. It asks which variant of a move you want, renders
it in Blender, shows you the preview, waits for approval, then writes Luau that builds the
KeyframeSequence in Studio. No rig file or Blender add-on needed.

![example](examples/punch_cross.gif)

## Install (Windows PowerShell)

```powershell
git clone https://github.com/JLKunakorn/roblox-r15-animator "$HOME\.claude\skills\roblox-r15-animator"
```

macOS / Linux: clone into `~/.claude/skills/roblox-r15-animator`.

## Needs

- Claude Code
- Blender (tested with 5.3, on Windows)
- ffmpeg (only for the GIF preview)
- Roblox Studio

Then ask Claude for something like "make an R15 punch".

## Run without Claude

```
blender -b --factory-startup -P scripts/r15anim.py -- examples/punch_cross.py out
```

If `blender` is not on PATH, use its full path (PowerShell):

```powershell
& "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" -b --factory-startup -P scripts/r15anim.py -- examples/punch_cross.py out
```

The spec file is Python and is executed. Only run specs you trust.

## Limits

Classic blocky R15 proportions, no weapon joint. Check every animation in Studio before shipping it.

---

สกิลทำท่า Roblox R15: ถามก่อนว่าจะเอาท่าแบบไหน ทำทีละท่า ให้ดูตัวอย่างและยืนยันก่อนไปท่าต่อไป

MIT License

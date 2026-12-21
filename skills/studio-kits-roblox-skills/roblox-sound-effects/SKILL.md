---
name: roblox-sound-effects
description: Prepares and adds sound effects to Roblox games, including trimming, levels, loops and variations. Use when adding footsteps, impacts, doors, engines or ambience, or when sounds play late, click, repeat annoyingly, or are too loud or too quiet.
---

# Sound effects

## Steps

`scripts/` is in this skill's own folder, so use its full path. If `python` isn't found, try `py -3` on Windows or `python3` elsewhere.

1. Look at the file first: `python scripts/sfx_prep.py info door.wav` shows length, loudness, silence at each end and whether a loop will click.
2. Fix it: `trim` for a late start, `level` for the volume, `split` for several steps in one recording, `loop` for wind or engines.
3. Use three or more takes for anything that repeats. Pick a random one, never the same twice in a row, and vary the pitch by a few percent.
4. Place it: a Sound inside a Part or Attachment plays from there. Set how far it carries with `RollOffMaxDistance`.
5. Play it in the game at the real distance, with everything else running.
6. Write down where it came from and its licence.

## Traps

- If the user chose a sound, use it as it is. Don't change its pitch or speed to "improve" it.
- A Sound inside something that is destroyed in the same frame never plays. Put it in an Attachment that stays.
- A loop that runs all the time gets irritating fast. Leave quiet gaps, or lower it after a few seconds.
- MP3 files often start with a little silence, which breaks loops. Upload loops as `.wav` or `.ogg`.
- Loudness is judged by ear. The same peak level can sound twice as loud.
- If the user says "that sound" is annoying, log which sounds play at that moment before you remove one.

## Done when

- You checked in a play test that the sound plays at the right moment (`IsPlaying`), and the user heard it.

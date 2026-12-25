---
name: voxel-creatures-sfx
description: Add layered, animation-synced 3D sound (SFX) to a Roblox creature, boss, vehicle, weapon, chest or object - roars, breathing, footsteps, wing beats, breath attacks, engines, swings, hinges, auras - from Roblox's official free sound libraries, chosen by measurement and mixed in Studio. Use when the user asks for a voxel model "con sonido", "con SFX", "ponle sonidos", wants an existing model to sound better, answers yes to "¿te agrego SFX?", or runs /voxel-creatures-sfx. For the general sounds of a whole game (UI, music, ambience) use roblox-sfx.
---

# Voxel Creatures SFX

Gives one model its sound. Reply in the user's language.

## When

- **Asked for ("un carro con sonido"):** include it without asking again, after the model and its animations work.
- **Not asked for:** when the model is finished, ask once: "¿Le agrego SFX al carro?" (say what it is). No → leave it.
- Read `references/taste.md` first: what this user has liked and disliked so far. It beats the recipes below.

Ask (with `AskUserQuestion`, only what is still open, recommendation first):

| header | question | options |
|---|---|---|
| Carácter | how should it sound? | three or four characters for THIS thing. Dragon: bestia realista · monstruo de fantasía · bebé tierno. Car: deportivo · V8 grave · eléctrico · de juguete |
| Presencia | how much? | Cine (loud, many layers) · Equilibrado · Discreto (for things that appear many at a time) |

## How a good sound is built

1. **List the moments**, from what the model really does: idle, each animation, each effect, start and end of each.
2. **Layer every big moment**, 2 to 5 layers with different jobs: *weight* (under 180 Hz), *body* (what it is), *edge*
   (over 2500 Hz, the only part a phone plays), *material* (ice, metal, wood), *tail* (debris, air). One file alone sounds
   cheap. Two layers with the same job only make mud.
3. **Charge, strike, sustain, release.** A quiet build-up makes the hit feel bigger.
4. **Never the same twice:** several ids for what repeats (steps, bites, growls), `vary` 0.05 to 0.15.
5. **Size is pitch:** giant 0.6 to 0.85, normal 1, small 1.2 to 1.5. Or `--size` for the whole bank.
6. **Hierarchy:** strike > roar > bite > steps and wings > aura > breathing. If everything is loud nothing is.

| thing | moments and what to look for |
|---|---|
| creature | breathing loop, growl now and then, steps (by weight and floor), wings, roar of 3 layers (big cat lowered + thunder + shriek), attack by element, bite (snap + crunch), death |
| vehicle | start, idle loop, engine under load, skid, brake, horn, door, crash |
| weapon | draw, swing (whoosh + element), hit by material, charge, hum of a rare one |
| chest, door | latch, hinge, lid stop, magic or coins inside, close |
| magic object | hum loop, pulse, pick up, break |

## Do it

1. **Find:** `python scripts/find.py "massive footstep impact" "thunder lion roar" ...` searches only the official
   libraries (Pro Sound Effects, APM, Roblox). Never use players' uploads: many are ripped from other games. Their naming
   is literal English ("Creature Growl", "Ice Crack"); if a query returns 0, use fewer words.
2. **Measure:** paste `scripts/measure.client.luau` with the ids in `execute_luau` (Client, game in Play). Silent. Gives
   loudness (`rms`), where the sound starts, weight and air. Titles lie: "Dragon Footsteps" turned out nearly silent.
3. **Write the bank**: copy `banks/dragon_ice.json`. The fields are explained at the top of `VoxelSFX.client.luau`. Put the
   measured `rms`, and `from` at the measured start, or it will sound late. `level` is the loudness you want.
4. **Install:** `python scripts/install.py bank.json --model <Name> --height <studs> --out <Name>_sfx_setup.luau`, run it in
   Studio in Edit. Needs the current `VoxelAnim` for steps and wings (`StepCue`, `FlapCue`).
5. **Check in Play.** Record with `video_capture` (it records sound, 30 s at most) while the animations run, then with
   ffmpeg: `ebur128` (aim at -20 to -16 LUFS for a demo, peak under -1 dBFS), left and right within 4 dB up close, and a
   spectrogram: each step, strike and wing beat must be visible, with something above 2.5 kHz in it.
6. **Send a video with sound** and ask for an opinion per moment. **You cannot hear it: say so.** You have measurements, the
   ear is the user's. Write what they say in `references/taste.md`, and fix the bank.

Server scripts only set attributes: `Roar`, `Slam`, `Bite`, `Attack`, `Draw` = `workspace:GetServerTimeNow()`; `Breath`, `Power`,
`Open`, `Engine` = true / false (event `open`, then `open_end`); `Dissolve` = true; `SFX` = false mutes;
`SfxVolume` = 0 to 2. `hold` in the bank is how long something must be held to deserve its `_end` (0 for a chest).

## Learned by measuring

- A lone `AudioEmitter` goes fully to one ear at 25 to 45 degrees. The script mixes a direct part in up close (`wide`).
- What repeats fast must never be cut by its next repeat: that is what a person calls "bugged". Measure the gap between cues
  in Play first. Give the layer at least 3 ids with `len` under twice the gap (each id is one voice), and a `fout` of
  half its length. Feet closer than `pair` (0.15 s) play `run` then `run_2`, a light touch.
- What cycles (wings, engine, wheels) needs the whole cycle: the push AND the way back, from several takes of the same
  series ("Wing Flaps 14" to "36"). One file repeated sounds generic. All takes in a layer should measure alike; one that is
  louder or noisier than the rest sounds like a fault.
- Several sounds at once add up: every place has a limiter. If the peak still passes -1, lower `gain`, not each layer.
- Lows at -23 dB are inaudible on a phone. Always give steps and auras an edge layer.

## Not done yet

Only the dragon bank is built and tested. The engine plays an `Engine` loop but does **not** bend its pitch with speed:
with the first car, add that (a layer that follows an attribute such as `Rpm`), test it, and save the bank in `banks/`.

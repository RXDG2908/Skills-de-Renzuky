---
name: roblox-game-pipeline
description: "Use FIRST for any new Roblox game, game idea or big feature to run the staged production workflow: tool check, vision, market and platform advice, style board, cinematics and small decisions, working mode (auto or staged, solo or subagents), plan, first proof (prototype, concept images or trailer), build loop with evidence, verify, release. For Roblox games this replaces generic brainstorming. Also when the user says 'make a game', 'what do you think of this idea', 'what should I make', 'what is trending' or 'let's start a project'; asks how autonomous to be or whether to use subagents; wants a prototype, concept art or trailer before building; when a step is judged by feel and the user should play it; when small decisions (cinematic, style, intro, music, loading screen) come up late; when the user asks 'is it all done?'; when work stalls without a working mode; when a built world looks bad or needs a makeover (section 7b). Run roblox-project-intake in stage 0-1 and roblox-market-research in stages 1-2."
last_reviewed: 2026-11-30
sources:
  - superpowers plugin 7.0.0 skills: brainstorming, writing-plans, executing-plans, subagent-driven-development, verification-before-completion, finishing-a-development-branch (read 2026-11-03; rules adapted, not copied)
  - roblox-project-intake, roblox-market-research, roblox-design-and-launch (section 1a), roblox-dev-workflow, roblox-cinematics, roblox-store-art-pack
  - Studio MCP `subagent` tool: this build (0.745) listed explore, screen_capture, unit_test
  - original (Roblox-specific constraints from shipping test games with an AI agent)
  - original field notes (2026-10 to 2026-12)
  - original Studio test 2026-11-25 (attribute changes during Play: server to client, client only, after Stop)
  - RoDesigner `make_ui` step `gameplay_screen` (prod dry runs on 2026-11-13: three device sizes, `concept_only`, 10 credits; inputs and the first field-test changes read in the service source the same day); `make_3d_model` step `image` render sizes (prod dry runs on 2026-11-14) and field patterns from one game's 9 generations (relayed by RoDesigner, 2026-11-14)
  - https://github.com/nexu-io/opengame/tree/skills/skills/openmotion-game (Apache-2.0, commit e2239d0, read 2026-11-27): references game-gates and game-brief, which opengame wrote, and review-rubric, game-stylization and game-design-system, its ports of the Higgsfield Websites handbook (MIT); rules reworded and adapted to Roblox, not copied
  - RoDesigner tool guide (`design_guide` topic `tools`), kit pack list and rodesigner.com (read 2026-11-30 and 2026-12-16)
---

# Roblox game pipeline: the staged game-development workflow

The superpowers plugin (if installed) gives generic habits: ask before building, plan before coding, execute with evidence, review before finishing. This skill adds what is specific to Roblox: one live Studio place, MCP tools, platform play patterns, art and cinematic choices, and publish limits. Use the plugin skills for the generic parts when they exist, and follow the stages below either way.

## 0. Rules for every stage

1. **Ask in small steps.** One topic per message, at most 4 questions in a round, each with a recommended default marked (D). Open question first ("tell me about the moment a player loves your game"), menus only when the user is stuck.
2. **Offer the skip.** The first message says: "Say 'just decide' and I will pick defaults and write them down." Then record every default in `docs/brief.md` as assumed, so it can be corrected.
3. **Show, tell, then offer**, whenever the choice is visual (look, UI style, characters, logo, loading screen, lighting) or about layout or motion:
   1. Show only the bundled examples that fit the idea's genre, audience and tone (at most 3-4). Skip cards that clash with the pitch, such as horror for a kids' gym tycoon, unless the user asks for them.
   2. Give 2-4 options in words, written for this game ("chunky cartoon gym: lime dumbbells, sunburst sky, thick black outlines").
   3. Ask: "Do you want example images of your own game in these options?" Offer the free route first (a greybox or UI mock in Studio, section 10a). An image generator the user has connected (RoDesigner, section 10, or another tool) is one more option, with its cost quoted first.
   4. Record the pick.
4. **Write decisions down** in `docs/brief.md` (what and why) and `docs/ledger.md` (rulings during work, format `Ruling: <what> - <why> - <cost if wrong>`). A decision not written will be lost when the session is compacted. Start each entry with the date and who decided (the user, or a default the agent picked); the latest entry on a topic wins. Give each generated or imported asset a status there (planned, generating, generated, inserted, verified, failed, or blockout for a stand-in), and re-read the ledger at the start of a session and after a compaction.
5. **Evidence before "done":** a task is done when its check ran and the output was read (playtest screenshot, console log, test result). Never claim success from intention.
   - A done task is not a done game. When the user asks "is it done?" or "how much is left?", answer for the whole playable game with a four-row table: verified in Play (with its evidence), unverified (with the reason), missing loop pieces, needs the user's decision.
   - Name every live path not yet run as unverified: DataStore save and rejoin, a real purchase, 2 players, a real phone, low graphics quality, assets rendering in the published place.
   - Works is not looks. For a visual task (UI, characters, art, effects), passing lint, tests and layout checks proves it works; done also needs a look verdict: the chosen mockup or reference beside our screen at the same viewport, a gap list per element, and the user's yes. One visual lane reported done on green checks and the owner rejected it (field note, 2026-11-08). For a 3D scene, a character or an effect, also sort the gaps under five heads (opengame `review-rubric`, adapted): light and atmosphere against the style board; poses and motion (no stiff default pose, no limb that snaps between frames); material parity (a prop in the main sightline as detailed as the hero model beside it); action feedback (every hit, pickup and press answers); camera stability (no swing, clipping or blocked view in tight spaces).
6. **Look up, do not recall.** At the start call `list_roblox_skills` on the Studio MCP (`list_skills` in older builds) and load the matching `rbx-*` skill with `get_roblox_skill`; read the live API page (`http_get`, see `roblox-dev-workflow` section 0) before using anything new, beta or renamed.
7. **The user owns taste and money.** The agent decides reversible technical details. The user decides look, tone, spending, publishing.
8. **Close Studio when done.** Each Studio window holds about 0.3-1.1 GB (measured 2026-11-03 and 2026-11-08), and many open windows slow or crash the machine: 4-5 lane windows plus a Cube generation place at 3.2 GB left a 24 GB Mac with about 250 MB free (2026-11-08). Cap open windows by free memory (about 3 on that machine with other apps open), close a lane's window while it is idle, and restart a generation place past about 2 GB (`roblox-pitfalls` section 5).
   - Before opening a place, list the open windows (`list_roblox_studios`) and their memory (`ps -axo pid,rss,command | grep -i "[R]obloxStudio"`; Windows `tasklist /fi "imagename eq RobloxStudioBeta.exe"`). With 3 or more open, tell the user and ask which to close. Never close another project's window yourself, and never kill, relaunch or sign in to a Studio window the agent did not open (a relaunched Studio can end at a login wall; field observation).
   - One window per project: reuse it instead of opening the same place twice. Note the PID of each window you open (process list before and after) in `docs/ledger.md`.
   - When a task, a gate or the session ends, or the window is no longer needed: stop play (`start_stop_play`), make sure the work is saved (code on disk through Rojo or Script Sync; parts and settings saved with Ctrl+S or published; no MCP tool saves the place, so ask the user to press Ctrl+S when Studio-only edits exist), close it by PID (`kill <pid>`; Windows `taskkill /pid <pid>`), never by name, and confirm with `list_roblox_studios`. A window with unsaved changes shows a save dialog and ignores `kill` (seen again 2026-11-20 with a scratch place opened from a file after Play had run): for a scratch place the agent opened, check the PID's command line names that file, then `kill -9`; for a window the user opened, or any place holding the user's unsaved work, ask the user to save and close it.
9. **Ask for keys and permissions at the moment of need**, with what, why, the exact clicks and how to confirm (`roblox-project-intake` step 1d). Never ask for key values in chat.
10. **Let a person judge the feel.** When the result is judged in the hands (core action, movement, combat, difficulty, scares, audio, phone controls), stop and ask the user to play it (section 7a) instead of judging from screenshots and building on a guess.
11. **No agent-built final art.** Outside greybox prototypes and playtests, props, units, characters, icons, logos and hero VFX come from Roblox Cube, Blender, the Creator Store, avatars or an image generator, never from parts the agent assembles (`roblox-dev-workflow` section 1).

## 1. Stages and gates

| Stage | Output | Gate (user says yes to move on) |
|---|---|---|
| 0 Tool check | Probe, then one table of Required / Recommended / Optional tools with status; setup offered for gaps, skips recorded (`roblox-project-intake` step 1) | Required tools OK before stage 7; optional ones set up or skipped |
| 1 Vision | Pitch, genre, audience, platforms (intake Round A); idea check with live data and reference games picked by the user (section 2) | Brief draft confirmed |
| 2 Market and platform fit | Market snapshot for the idea (`roblox-market-research`) and up to 3 pieces of advice from `roblox-design-and-launch` 1a (solo-viable, session, devices, max players) | Accept or reject each |
| 3 Look | Style board result, palette, art sources (section 3) | Style lane picked |
| 4 Moments and small decisions | Cinematics (`roblox-cinematics`), intro, loading screen, logo, music, tutorial, etc. (section 4) | Decision cards answered or defaulted |
| 5 Working mode | Control level and agent mode (section 5) | Both chosen |
| 6 Plan | `docs/plan.md`: small tasks, each with files, done-definition and check; art source per asset class chosen with the user (section 6a) | User reads the task list |
| 6b First proof | User picks: core-fun prototype, concept images, concept trailer, or straight to the build (section 6b) | Prototype verdict written, or concept assets reviewed |
| 7 Build | Greybox first, then loop, then art, then polish (`roblox-dev-workflow`); the user plays at feel checkpoints (section 7a) | per working mode; checkpoint notes in `docs/playtests.md` |
| 8 Verify | Full playtest on phone-size and PC, cinematic exits, failure paths (`roblox-dev-workflow` 4b); a final user session on PC and a real phone | Evidence list |
| 9 Release | `roblox-release-automation` (gates in 4a); user does the hand steps | User approves publish |

Do not start stage 7 before 3, 4, 5 and 6b are answered or defaulted and every Required tool from stage 0 passes. Changing an answer later is allowed: update the brief and say what rework it causes.

Stage 0 runs before the first question, also when the user opens with an idea. Show its table in the same message as the first answer, so the user can set tools up while planning goes on.

## 2. Market and platform fit (stages 1-2)

**Idea check first.** When the user asks "what do you think of X" or names a genre, answer from live data, not memory: run `roblox-market-research` (`market.py charts`, `keyword` for 2-4 terms of the idea, `game` and `history` for the top 1-2 competitors) and cite the numbers with the date. Then give:
- Crowding: rank-1 and top-10 CCU for the keywords, share of results under 90 days old.
- Twist test: one thing the idea does that the top clone does not. No twist, no green light.
- Size for week 8, not launch week: the competitor's half-life from `history`.
- Live-ops load: what the first 4 weeks of updates would be (section 4, Live ops card).

**Reference games, right after the idea check.** Settle which live games this one learns from before the brief is fixed:
1. Ask: "Which 1-3 Roblox games feel closest to what you want? Names or links; none is fine." Reuse the intake answer if there is one.
2. Always propose 3-5 more from the idea check's data: the leader for the idea's keywords, a riser under 90 days old (`charts` flags `rising`, RoTerminal `rising?genre=` or `screen?theme=`), and one that does the core action differently. Skip games whose players fell below half their peak (`history`), unless the user named them.
3. Send one sheet of the user's and the proposed games: `python3 -I <roblox-market-research dir>/scripts/ref_sheet.py "<name>" <universe id> ... --out refs.png` (first thumbnail, icon, players now, age, last update). Add one line per game: why it is here. The sheet holds other creators' art: send it, never commit or upload it.
4. The user picks 1-3 and says, per game, what to take: core loop, progression and economy, layout (base or HUD arrangement), monetization, look, onboarding. Then run `market.py game` on each pick for passes, max players, update cadence and the badge funnel.
5. Record in the brief one line per pick: `Reference: <name> (<universe id>) - take: <parts> - avoid: <parts>`. Later stages read these lines: the style board (section 3, only when the look is taken), the layout table (section 3, step 5), the first-reward and monetization checks.
6. References steer; they are never copied. No names, characters, art, maps or text from them (`roblox-design-and-launch` section 6), and the twist test above still applies: a "make it like X" with no twist gets the twist question.

Then the platform checks: run the checks in `roblox-design-and-launch` section 1a and give the developer at most 3 pieces of advice, each as "pattern -> your plan -> suggested change" with the evidence grade. Typical ones: playable alone, a complete mini-loop in 5-10 minutes, first reward within 30 s for a simulator (5 recent hits: 2-27 s, `roblox-market-research` section 7) and 2 minutes at most otherwise, friend hooks as a bonus, phone and PC from day one, max players chosen from the design.

With RoDesigner connected (section 10): `project` step `create` keeps the brief and style in one project (free), so every later RoDesigner step draws on them.

## 3. Look and style board (stage 3)

Ask for taste with pictures, not adjectives.

0. **Show the lane cards that fit, and tell.** `assets/lanes/` holds eight original concept images, one per lane (see `assets/lanes/README.md`, column "Fits"). Pick the 3-4 lanes that fit the genre, audience and tone, build a sheet of only those with `python3 -I <skill dir>/scripts/style_board.py out.png --only a b c`, and send it. Mention in one line that other lanes exist. Next to the sheet, describe each lane in one line set in this game ("cozy pastel gym: mint mats, peach walls, soft morning light"). The user can also pick two and ask for a mix.
1. The **style lanes**:

   | Lane | Look |
   |---|---|
   | Chunky cartoon | thick outlines, saturated colors, rounded forms, sticker-like UI (see `roblox-ui-genre-studs`) |
   | Classic blocky | Roblox bricks and studs, primary colors |
   | Low-poly stylized | flat shading, few colors per object, soft light |
   | Painterly or cel anime | outlines on characters, flat color fills |
   | Cozy pastel | soft light, rounded props, muted palette |
   | Dark realistic or horror | low light, fog, desaturated palette; mascot horror (bright cartoon characters in dark spaces) is a common sub-lane |
   | Neon or sci-fi | dark base, glow accents |
   | Voxel | everything built from cubes: low-res (about 15 blocks tall, flat color per part) or high-res (about 30 blocks tall, per-block shading); recipe in `roblox-blender-export` section 4 |

2. After the user leans toward a lane, add real references from live games of the same genre for that lane (not for all eight): run `roblox-launch-benchmarks` `scripts/collect.py` then `scripts/art_fetch.py` (thumbnails land in `thumbs/`), or search the genre on the charts. Make one labeled contact sheet (Pillow) with the lane names.
3. Show it to the user: send the PNG (`SendUserFile`) or publish a private Artifact page. Ask: "Which lane is closest? Which one is the opposite of what you want?" Then offer to show the game itself in the 2-3 closest looks, especially when no lane fits, the user wants a mix, or describes a look the cards do not show: a Studio greybox in each look (free), or one image each from an image generator the user has connected (cost quoted first). Each image shows the game's own scene (its setting and core action, for example a member lifting in a small gym), only the look changes (section 10a). Examples of finished screens: `assets/examples/` (loading screen) and `roblox-ui-genre-studs/references/` (stud-style HUD, shop, quests, rewards).
4. **UI style**, right after the lane: `assets/ui-styles/` holds five example screens (soft dark, stud chunky, bright cards, dark flat, sci-fi); the first four are each a 2025-26 hit's screen redrawn with its UI kept and our own content, as dense as the real game, and sci-fi is our own plainer Studio render (see its README, column "Fits"; themed looks such as cozy wood or anime gold are words only). Show the 2-4 that fit the genre and lane (`style_board.py ui.png --dir <skill dir>/assets/ui-styles --only ...`) and describe each in one line set in this game. If the user names a game whose UI they like, show live frames of it (`scripts/ui_refs.py`, never committed). With the RoDesigner MCP connected, `make_ui` step `find` (free) searches UI screens of top Roblox games by genre, screen and device, and step `get` opens one with its measured layout (credits on the first open in a project). After the pick, ask "Shall I make a design that matches your game's tone and manner?" and offer a Studio mockup (free: `scripts/ui_style_mock.luau` builds a real ScreenGui in the game's place with bundled or the game's own icons and items) or, only when RoDesigner is connected or the user asks for a painted image, a RoDesigner screen preview (`make_ui` step `gameplay_screen` with `ui_style`; credits, `dry_run` first); the README has both. The pick decides the UI skill: stud chunky goes to `roblox-ui-genre-studs`, sci-fi and military looks to `roblox-ui-genre-scifi`, the others to the UI rules in `roblox-engine-2026` with the README's build notes. Placement and sizes follow `roblox-ui-layout` in every style.
4a. **World props**, right after the UI style: rank the popular free store packs for the chosen lane (trees, rocks, plants, fences), insert 2-4, render them side by side in the game's place and send the sheet with one line per pack; the user picks one (`roblox-store-art-pack` section 3a, with a tested table per lane). Hero props and landmarks are not picked from the store.
5. Record in the brief: chosen lane, UI style, world-prop pack (`World kit: <pack id>`), 3 palette colors, one per role (scenery, kept calmer than what the player uses; heroes and the things the player uses; one signal hue kept only for what the player must notice, such as hazards, pickups and objectives; opengame `game-stylization`, judgment), line weight, the font pair (picked from a specimen screenshot, `roblox-ui-typography` section 2), 2-3 reference file paths in `assets/refs/` (private notes, never shipped or uploaded), and the "avoid" lane. When the game's layout follows a reference game (bases in a row or arc, a stadium, a shop floor, a HUD), also record a table of the reference frames' concrete properties before any layout work: arrangement, entrance position and width, spacing, HUD zones. Layout tasks start from that table. With the RoDesigner MCP connected, fill it from `make_ui` step `get` on one frame per screen (same device as ours, `has_layout`) and pin that frame with step `pin` as the screen's anchor; for a 3D area (plot, shop, zone) `make_map` step `find` finds the frames, and its steps `get` and `pin` open and pin one. Take arrangement and measurements only; art is never copied (step 6).
6. Rules: live-game references are other creators' work: they steer direction and are never copied, traced or uploaded as the game's art. A frame of a clip, link or image used as a reference (the user's, another game's or one from the RoDesigner reference library) may be an image-generation input that steers the look (owner's decision, 2026-11-30), but the result must not reproduce the reference's characters, names, logos or text (`roblox-design-and-launch` section 6). The lane cards and the example images in this plugin are ours or the owner's own. Logo and icon follow `roblox-store-art-pack` section 6.

With RoDesigner connected (section 10), after the free board: `make_ui` and `make_map` step `find` add real-game screens and worlds (search free); `make_map` step `game_scene` draws a moment of play in each lane and `make_ui` step `gameplay_screen` a HUD concept (credits, `dry_run` first).

## 4. Moments and small decisions (stage 4)

Ask these as **decision cards**: one line, a default, one more question only if the answer is yes. Ask them in 2-3 rounds of up to 4, grouped as below. If the user says "all defaults", write the defaults. Visual cards (loading screen, logo, hit effects, lighting mood, UI style, cinematic style) get example images when the user hesitates or asks "what would that look like" (section 10a).

| Group | Cards (default in brackets) |
|---|---|
| Moments | Main feeling [1-2 from `roblox-design-and-launch` section 1c; obby or combat "I did it", simulator or tycoon "Look at mine" and "I did it", horror "Phew", roleplay or social "Better with you"] ; Cinematic at all? [none until the loop is fun; if yes, `roblox-cinematics` section 1] ; first-join intro [short, skippable] ; boss or unlock moment [4-6 s, skippable] ; ending [none yet] ; one clip-worthy moment [name the 5-second moment a player would record and share: a huge reveal, a steal, a jump scare] |
| Feel | Camera [third person, shoulder only if shooter] ; hit feedback and screen shake [on, with a setting] ; haptics on phone [off] ; music [one looping track + SFX set] ; SFX style [matches lane] ; signature reveal or celebration [one, tiered by rarity or effort, skippable; `roblox-fun-effects`] ; status other players see [aura, trail or title with a free path, if the game has rarity] |
| Onboarding | Tutorial [learn by doing in the first 2 minutes] ; loading screen [custom, themed, skippable] ; first reward time [under 30 s for a simulator, under 2 min otherwise] ; first screen assets [only what the first screen shows load before play; the rest loads in the background or on demand, `roblox-store-art-pack` section 7] |
| Brand | Game name and logo [after core loop is fun] ; icon and thumbnails [late, `roblox-store-art-pack`] ; trailer [no] |
| Social | Friend bonus [on] ; private servers [free] ; leaderboard [yes if score-based] ; chat [platform default] |
| Systems | Daily reward [after the loop works] ; shop and passes [after the loop works, `roblox-design-and-launch` section 2] ; localization [English first, strings in a table] ; accessibility options [text size, shake toggle] |
| Live ops | First 4 weeks after launch [one content drop per week, planned before launch] ; seasonal hook [next platform season or holiday] ; codes and events [codes at launch, one event in weeks 2-4] ; before each update [the checklist in `roblox-dev-workflow` section 7] |
| Combat and rounds | Combat in the game? [if yes, `roblox-combat-tools`] ; rounds, lobby or teleports? [if yes, `roblox-match-flow`] |

Write the answers into the brief under "Moments and feel". Put open items in "Open questions".

## 5. Working mode (stage 5)

Ask two questions, with a recommended default for each.

**A. Control level (how often the agent stops)**

| Mode | Behavior | Use when |
|---|---|---|
| Auto (D after the plan is approved) | Runs every task; stops only for the four stop conditions below; posts a ledger and evidence at the end | Mechanical work, user wants a finished slice |
| Stage gates (D for new games) | Stops after greybox, after art pass, after polish: shows screenshots and asks go or change | New game, taste matters |
| Task by task | Stops after every task | User learning, risky systems (saves, purchases) |

**B. Agent mode (who does the work)**

| Mode | Behavior | Use when |
|---|---|---|
| Solo inline | One context does all tasks, one fresh-context review at the end | Small slice, tightly coupled edits, lowest cost |
| Subagents | Fresh agent per task, review after each (superpowers `subagent-driven-development`) | Long plan of independent tasks, file-only work |
| Hybrid (D) | Solo for live Studio edits; subagents for read-only and file-only jobs | Most Roblox work |

Roblox constraints that decide this:
- **One live place.** Studio edits through MCP change one shared state. Two agents editing the same place collide, so Studio edits stay with one agent at a time.
- **Safe to delegate:** research, reading code, reviewing a diff, screenshot QA (the Studio MCP `subagent` tool listed `explore`, `screen_capture`, `unit_test` in build 0.745; `playtest` needs the Playtest Agent beta), Luau modules and Lune tests in a Rojo project, Blender assets built headless or in the agent's own Blender instance (`roblox-blender-export` section 8; only one agent at a time uses a shared live Blender).
- **Never delegate:** taste decisions, spending Robux or credits, API keys, publishing, DataStore schema decisions.
- **Briefs and lanes:** every subagent brief and every parallel lane follows `roblox-dev-workflow` (parallel lanes: section 5; brief rules and the commit and ledger rule: section 8).
- **Four stop conditions** (any mode): an irreversible or destructive operation; a security-sensitive action; a side effect outside the dev place (publish, merge, push to shared branch, spend credits); a plan so broken that every path forward is a guess (the same core-loop P0 back after 2 fix rounds counts, section 7). Everything else is decided, written as a `Ruling:` line, and the work continues. Planned playtest checkpoints (section 7a) are not extra stops in Auto mode unless later tasks build on that feel; otherwise they wait for the end.
- **Unattended runs** (overnight): keep the gates, write every decision as a `Ruling:` line with its cost if wrong, and end with a summary in `docs/progress/` in the user's language: how to play, an evidence table, the rulings, known issues and what only the user can do. Hand over a build checked against HEAD (`roblox-dev-workflow` section 6) and close the Studio windows the agent opened by PID.

Record both choices in the brief ("Working mode") and repeat them back in one line.

## 6. Plan (stage 6)

`docs/plan.md` is a list of small tasks (about 15-60 minutes each). Each task has:

```
T07 Boss reveal cinematic
Files/places: ReplicatedStorage/Cinematics/BossReveal, StarterPlayerScripts/CinePlayer
Depends on: T04
Why: the unlock moment the brief asks for (brief, Moments and feel)
Done when: shot list played, Skip works on touch, camera restored after skip and death
Check: playtest screenshot per shot + console clean
Playtest: user - watch it once, skip it once: too long? (section 7a)
Mode: solo (live Studio)
```

Add a loading budget (tier 0 assets and size) to the plan. Order: greybox of the core loop, then the progression engine, then onboarding, then art, then moments, then polish, then economy and monetization, then store art. Tag tasks `solo` or `delegate` so the working mode is already applied. Add a `Needs user:` line to every task that needs a permission, key or hand step (`roblox-project-intake` step 1d, for example Studio access to data stores before the first save test), so the agent asks right before that task, not at the start. Add a `Playtest: user` line to every task whose result is judged by feel (section 7a). Add a `Why:` line to every task that builds a feature: one sentence on what the player gets from it, plus the reference screenshot (or reference-table row) or the request in the brief that it maps to. A feature with no such source is not planned. When the game follows a reference, a feature the reference lacks needs a line in the brief (the twist, section 2) or the user's yes. A decision-card answer or an assumed default recorded in the brief (section 4) counts as the request. Put the riskiest or least understood task first when it can change the design (spike it).

## 6a. Art source per asset class (before writing art tasks)

List the asset classes (for example machines and furniture, building kit, characters and creatures, pets and pickups, icons) and, for each, the tools this session can really use (probe again: Studio MCP, RoDesigner `get_credits`, Blender `get_addon_status`):

| Tool | Cost | Good at | Not for |
|---|---|---|---|
| Parts built by script (agent writes `execute_luau` or Rojo model files) | No credits; instant; edit in Studio | Blocky props, machines, furniture, buildings, map structure; the classic blocky lane fully, chunky cartoon only for shapes (no thick outlines) | Organic or detailed shapes; many parts per repeated prop (keep counts low, reuse one model) |
| Roblox Cube (Studio MCP `generate_mesh`) | No credits; rate limited (1-2 jobs at a time) | Static props, furniture, machines, vehicles; a reference image keeps the look | Rigs; exact modular sizes |
| RoDesigner image steps (`make_3d_model`, `make_ui`, `make_effect`) | Credits, `dry_run` first | 2D art in the project's style: `make_3d_model` step `image` (one object), `make_ui` steps `icon` (item card art) and `ui_icon_sheet` (3 or more of the game's own item icons), `make_effect` step `particle_sheet` (static particle variants); its kit pack `icons` renders inventory icons from the game's own 3D models | 3D meshes and rigs; standard HUD icons (one Creator Store pack) |
| `generate_procedural_model` | No credits; 50 per 24 h | Scalable part-built objects (shelves, fences, stairs) for greybox and prototypes only: a part build is never final art (`roblox-dev-workflow` section 1) | Organic shapes; final art |
| Blender (scripted) | Free, slowest | Rigs and animation, modular kit pieces with exact sizes (walls, floors, trims), voxel animals | Many detailed props fast |
| Creator Store | Free | Fillers, audio, world props from the pack picked in stage 3 (`roblox-store-art-pack` section 3a), standard UI icons (one voted icon pack, section 4) | Hero assets (quarantine first) |

- When a class covers many assets and the user has not seen the options, run a **bake-off**: make the same object (one machine, one pet) with each available tool, screenshot them side by side in Studio (or a sheet with `scripts/style_board.py`), and let the user pick. Quote the cost of paid tools first. Never mark one option (D) and skip the others unseen. Replacing an asset the game already has (a character, a pet, a machine) is a bake-off too, with the old asset as one option: never swap without a same-camera side-by-side against the old one at play distance, label each with the tool that really made it (parts by script, Blender primitives, Cube, AI 3D), and keep the new one behind a flag (a `Tuning` value or attribute, section 7a) until the user approves.
- Judge from the samples, not from memory: "AI output has inconsistent style" is not true of Cube with a reference image; the raw-mesh warning in `roblox-blender-export` section 9 is about the Blender MCP generators.
- When parts are in the mix, settle the part look before building: send `assets/part-looks/stud-surfaces.jpg` (studs on every face, new-part default, smooth, faint stud texture; real Studio renders) and `materials.jpg`, describe each option in one line set in this game, and record `Part look:` in the brief. The README there has the property settings and a helper.
- Record the result in the brief as `Art source: <class> -> <tool> (<reason>)` lines and tag the art tasks with it.

## 6b. First proof (after the plan, before the full build)

Moved to [references/6b-first-proof.md](references/6b-first-proof.md) (paths in it start at this skill's folder): the four first-proof routes after the plan (core-fun prototype, concept images, concept trailer, straight to the full build), when to pick each and how to make each, free or with RoDesigner. Read it when the plan is approved.

## 7. Build loop (stage 7)

Per task: read the task and brief, do it, run its check, read the output, commit, write the ledger line, tick the task. Use `roblox-dev-workflow` for tools and `roblox-pitfalls` when MCP or publishing misbehaves. Saves: `roblox-data-saves`. Enemies, allies, bot fill: `roblox-bots-npcs`. Weapons, hit detection, Server Authority: `roblox-combat-tools`. Rounds, lobbies, teleports, leaderboards: `roblox-match-flow`. Sound, effects, lighting: `roblox-feel-audio-vfx`. Reveals, auras, rarity and celebrations: `roblox-fun-effects`. Character motions (exercise loops, sitting, interactions): `roblox-character-motion`. Character, creature and unit looks (silhouette, size, roster): `roblox-character-design`. Fonts and text: `roblox-ui-typography`. Camera moments: `roblox-cinematics`. On a failure, find the cause before changing code (`superpowers:systematic-debugging`). Spikes (throwaway builds to feel something out) are allowed and labeled as spikes; their lessons go back to the brief.

With RoDesigner connected, after the free route for each kind of work (section 10 has the table): UI: kit pack `lint`, then `make_ui` step `lint` on the five sizes until errors are 0, and step `ui_icon_sheet` for the game's own items; world: `make_map` steps `find`, `get` and `pin` for one anchor per area; characters and props: `make_3d_model`, then `rig_3d_model` and `make_motion`; effects: `make_effect` (step `find` for a ready effect, `request` for a custom one); motion timing: `make_motion` steps `find` and `get`. Searches and lint runs are free; making, opening and fetching cost credits, `dry_run` first.

- **Apart from labeled spikes, build only what the plan lists.** A feature outside the plan (for example a minigame nobody asked for) needs its `Why:` line first (section 6); with no reference and no request behind it, it is not built. A decision-card answer or an assumed default recorded in the brief (section 4) counts as the request.
- **Walk the player path before reporting a layout or loop task done.** In Play, drive each step with real input (`character_navigation`, or `Humanoid:MoveTo` from a Client `execute_luau` call, to walk; `user_keyboard_input` and `user_mouse_input` for actions; `roblox-studio-ai-tools` section 2, `roblox-pitfalls` section 3 'Input tools'), not by firing remotes or writing state from a script: spawn -> core action -> reward -> spend or upgrade -> back to the core action (adapt to the game's loop). For each action write the player's intent in one line and check the game allows it where the player would try it (for example using or selling an item straight from the hand). Check reachability: a feature placed where the player can never go is dead code. Scripted scenarios and debug hooks stay valid for setup and regression (`roblox-dev-workflow` section 5 step 4), not for this acceptance walk.
- **Check the numbers against each other before a level or layout task is done** (opengame `game-design-system`, adapted): each gap and ledge against the avatar's jump (at the defaults it rose 7.27 studs and stayed 0.567 s in the air, `roblox-feel-audio-vfx` section 6, so it travels about 9 studs while airborne at WalkSpeed 16, by arithmetic; measure again when the game changes jump, speed or gravity); each door, tunnel and bridge against the avatar plus the room the camera needs behind it; each goal, price and win threshold against what a player can earn or reach in the time the brief allows. One mismatched value breaks play without an error.
- **When one task or sub-feature runs much longer than the plan said, pause and report:** what is done, an explicit list of what is left (the table in section 0, rule 5), then re-plan before going on. In Auto mode this is a message, not a wait for approval.
- **Sort what the checks find, and cap the fixing** (opengame `game-gates`, adapted; the P1 split is judgment):
  - **P0 blocks:** an error, a freeze, a broken hard fail from the brief, a failed self-test (`roblox-pitfalls` section 3), a frame rate that collapses on a device. Fix it first.
  - **P1 hurts play:** core feel, difficulty, readability, UI clipped or covered. Fix what a check can confirm (layout, readability, a value off its target) in at most 3 rounds, then hand the rest to the user; feel goes to a user playtest (section 7a), not to more agent rounds.
  - **P2 is polish** and rare edge cases: log it under `Known gaps (P2)` in `docs/verification.md` and go on.
  - **The same core-loop P0 back after 2 fix rounds:** stop tuning numbers, offer the user 2 other mechanics for that step with what each changes, and let the user pick; record the pick under `Brief changes` (`roblox-project-intake` step 3).
  - **Never make a check pass by weakening it:** no looser threshold, no bot or walk that reads state the player cannot see, no skipped scenario reported as passed. A check that did not run goes in the report as unverified, with the reason.
  - **End the build report** with the 3-5 `Tuning` values that matter most (section 7a), at most 5 numbered P2 gaps (biggest first, one line each, "N more in docs/verification.md" when there are more) and one question: which to fix and which to leave.

## 7a. Feel checkpoints: the user plays

The agent checks what a machine can measure: errors, console, layout, screenshots, saves, PASS/FAIL scenarios. It cannot feel input delay, fun, fear, boredom or a sore thumb. At those points it stops, hands the game to the user and asks, instead of guessing and building on top.

| Checkpoint | Why the agent cannot judge it | Ask (1-5 plus one line) |
|---|---|---|
| Core action and its feedback (6b A, first greybox) | Timing between input, sound and number pop is felt, not seen in a screenshot | Fun within 30 s? Want to press it again? |
| Movement and camera (walk speed, jump, camera distance, shake) | Floaty, heavy or dizzy only shows in the hands | Too slow, right or too fast? Any dizziness? |
| Combat and hit feel (hit timing, knockback, cooldowns, enemy damage) | Fairness and impact depend on reaction time and latency | Did hits land when you expected? Were deaths fair? |
| Difficulty and pacing (first 10 minutes, jumps, upgrade costs) | Frustration and boredom are personal; the agent knows every answer | Where did you get stuck or bored? |
| Onboarding (first 2 minutes) | A first-time player does not know what the agent knows; best tested by someone who has never seen the game | Did you know what to do without reading? |
| Scares, tension, cinematics | Timing works on people, not on logs | Surprised or scared? Too long? |
| Character motions (exercise loops, interactions, emotes) | Contacts are measured first (`roblox-character-motion` section 7); weight and timing are felt | Looks like the real move? Too fast or slow for the reward? |
| Rolls, reveals, rare drops, celebrations | Excitement and "too long" are felt; tier timings are judgment (`roblox-fun-effects`) | Did you want to show someone? Skip anything? |
| Audio mix and music | Loudness and annoyance on real speakers over 5+ minutes | Anything too loud or tiring? |
| Phone controls | Thumb reach and button size on a real phone, not the emulator | Anything hard to tap or under your thumb? |
| Social and multiplayer fun | Needs real people together | More fun with a friend? |
| Main feeling (brief, `roblox-design-and-launch` section 1c) | Whether a feeling lands is felt, not logged | Did you feel it? At which moment? |
| Before release (stage 8) | Overall | Would you play again tomorrow? |

Do not ask the user to find what a test can find (errors, overlaps, saves, purchase failure paths, a blocked entrance, a feature the player cannot reach).

1. **Plan it.** Feel tasks carry a `Playtest: user - <what to try>` line (section 6). Batch them: one 5-10 minute session after a group of feel tasks, not one per number. In Stage gates mode the session joins the gate.
2. **Make changes cheap.** Keep feel values (speeds, cooldowns, costs, shake) in one `Tuning` ModuleScript or as attributes. Values the user tunes while playing go in attributes on one `Tuning` folder in ReplicatedStorage that the code reads through `GetAttributeChangedSignal` or at each use, so a change made during Play applies at once and many values fit in one session. Tested in Studio Play (2026-11-25): two server-side `SetAttribute` changes 0.5 s apart both reached a client handler; a change made on the client stayed there (the server still read the old value), so change values the server reads on the server side of Studio's client/server toggle; everything changed during Play was gone after Stop, so write the chosen values back in Edit. For a close call, build 2-3 variants the user can switch during play with a key and ask which is best. Dev keys and commands (variants, set health, skip a stage, slow motion, effects off) are for dev builds only and run behind a server-side `RunService:IsStudio()` check (`roblox-release-automation` section 4a).
3. **Hand over.** Stop any MCP play session and save, then give: where to play (Studio Play, F5; Server & Clients with 2 clients for multiplayer; a phone through the private test place or the Playtest audience, `roblox-design-and-launch` section 4), 2-4 things to try and how long. The agent does not edit the place or start play while the user plays.
4. **Measure while they play.** Print key moments to the Output (first reward time, deaths, upgrades bought, where the player stopped) and read them afterwards with `get_console_output`, so the answers come with numbers.
5. **Ask and record.** At most 4 questions, 1-5 plus one free line. Write the session to `docs/playtests.md`, then turn each answer into keep, change or drop with a task:

   ```
   PT03 2026-11-03 | build a1b2c3d | user, PC Studio, 8 min
   Tried: jump A/B/C, first upgrade
   Said: core action 4/5, jump B best, first upgrade too slow
   Data: first reward 1:40, deaths 3
   Next: JumpPower 50 -> 46 (keep B); upgrade cost 100 -> 60 (T13)
   ```

6. **Skipped?** Write `Ruling: playtest PT03 skipped - feel assumed - rework if it feels wrong later` in the ledger and go on.

## 7b. Look redo of a built world (makeover)

Moved to [references/7b-makeover.md](references/7b-makeover.md): nine steps to redo the look of a built area, from the user's faults through drafts in 2-3 directions to a checked, reversible rebuild. Read it when the user says a built world looks poor or asks for a makeover.

## 8. Verify and release (stages 8-9)

- Evidence list in `docs/verification.md`: client and build, the player path walked (section 7), phone screenshots from the Device Simulator and PC screenshots, console clean, failure paths, cinematic exits, save and rejoin, each other live path from section 0, rule 5 run or listed as unverified, each hard fail from the brief with PASS or FAIL (`roblox-project-intake` step 3), and the `Known gaps (P2)` list (section 7).
- A final user session (section 7a, last row) on PC and on a real phone, recorded in `docs/playtests.md`.
- Review the whole branch once with a fresh-context reviewer.
- Release follows the gates in `roblox-release-automation` section 4a. The agent never publishes or merges without the user's explicit yes, and hands back the manual steps (maturity questionnaire, age check, icon and thumbnail upload).
- With RoDesigner connected: verify ends with the lint's done rule on all five sizes and `make_ui` step `capture` of the HUD and one open panel (free); release starts with `make_store_art` step `game_icon`, then step `set` for thumbnails and the loading screen in the icon's style (credits, `dry_run` first), and the store-art gate in `roblox-release-automation` section 4a. After launch: `roblox-dev-workflow` section 7.

## 9. When the user changes their mind

Update the brief, list the tasks affected, and say the rework cost in one line before continuing. Do not silently keep building on an old decision.

## 10. Optional: RoDesigner (only when connected or the user asks)

Moved to [references/10-rodesigner.md](references/10-rodesigner.md) (paths in it start at this skill's folder): the RoDesigner MCP: its seven tools, the rules for paid steps, which tool fits each stage, and 10a, example images for any design choice (look, characters, UI style, loading screen, effects). Read it when RoDesigner is connected or the user asks for it, and read 10a whenever a visual choice needs example images.

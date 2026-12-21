## 6b. First proof (after the plan, before the full build)

When the plan is approved, ask once, several picks allowed: "Before the full build, what do you want to see first?"

| Option | You get | Needs | Cost |
|---|---|---|---|
| A. Core-fun prototype (D) | A playable greybox of the most-repeated action, its feedback, the first reward and one upgrade | Studio MCP | 1-3 plan tasks, no credits |
| B. Concept images | 3-6 stills: key art, one gameplay screen, the clip-worthy moment, the hero character or creature | Greybox screenshots, or an image tool the user has connected (for example RoDesigner, section 10) | Free with greybox; credits per image when paid, quoted first |
| C. Concept trailer | 15-30 s video made from B's stills: 3-5 shots, captions, title card | A written storyboard (RoDesigner `make_map` step `film_scene` can draw its stills), or a video tool the user has connected | Free as a storyboard; more than B when paid, quoted first |
| D. Straight to the full build | Stage 7 as planned | - | - |

Pick A first when the core action is the risk; B or C first when the pitch or the look is the open question (the user wants to show friends or a team). B then C, and A plus B, are common.

**A. Core-fun prototype**
- Build it in the real project as the first greybox tasks, not in a throwaway place, so stage 7 continues from it. Tag those tasks `Prototype` in the plan.
- In: the minute-to-minute action, one sound and one number pop as feedback, the first reward, one upgrade, the twist if it is mechanical. Placeholder parts and default UI.
- Out: saves, shop, monetization, art pass, cinematics, loading screen, settings.
- Test: the agent playtests through Studio MCP (screenshots, console), then the user plays it in Studio or on a phone through a private test place (`roblox-release-automation`), following section 7a steps 3-5. If multiplayer is the point, use Server & Clients with 2 clients.
- Verdict from three questions: does the action feel good within 30 s? Does the player want the next upgrade? Does the twist show in the first 2 minutes? Write keep / change / drop to `docs/ledger.md` and update the plan before stage 7.
- After a passing prototype the next feedback is often about looks and anticipation (one project, C). Have a current-vs-target table ready: one row per beat (effect, motion, sound, model), with a same-angle screenshot next to the concept image. It turns broad feedback into scoped tasks; then run the art bake-off (6a).

**B. Concept images.** Free: greybox screenshots of the key scenes with Studio MCP `screen_capture`, or Blender renders. With RoDesigner connected (section 10):
- If the game has no RoDesigner project yet: `project` step `create` with name, genre, our `docs/brief.md` as `brief` (its `art_direction` is an object: summary, palette, shape_language, mood, ui_style) and `style` (free).
- The clip-worthy moment as players will see it: `make_map` step `game_scene` (the running Roblox game without a HUD; `camera` `third_person` or `first_person`; describe the place and its objects, what the player does and holds, the outfit and the time of day, and leave out poster words such as key art, cinematic or speed lines). Key art: `make_map` step `film_scene` (an illustrated frame; the description names shot, action, camera and lighting). Both: default 16:9, up to 1200 characters, `character_image` keeps the hero on model. The hero character or creature: `make_3d_model` step `image` (one object on a plain background). `dry_run` first, show the credits, wait for yes. Put the style lane, palette and "Roblox game, blocky avatar proportions" in the description. Never name other live games or their characters.
- Poll with `get_task`, show the images, and make the one the user picks the project's style reference (`project` step `update` with `style.conceptImageUrl`): later assets follow it unless a call passes its own `image_url`.
- Save copies to `assets/concept/` with `assets/concept/README.md` (prompt, kind, credits, date). They steer direction; they are not shipped art.
- The gameplay-screen still, with RoDesigner connected: `make_ui` step `gameplay_screen` draws a preview that reads as a screenshot of the running game on a device, with the HUD you list (10 credits in a dry run on 2026-11-13; quote the live number). Use it to agree one screen (battle, lobby, boss, an open shop) with the user before building it. One owner turned down painterly key art for that job and accepted only images that read as real play with a HUD (field note relayed by RoDesigner, 2026-11-13). The free route still comes first: a Studio greybox or a kit mock.
  - `device` sets the frame: `phone` (default) 1744x800, `tablet` 1728x1200, `desktop` 1920x1080. On phone and tablet it draws Roblox's thumbstick ring and jump button, except while a `panel` is open.
  - `hud` lists what the screen shows: `counters` (label and value), `buttons` with `buttons_side`, `actions` (the buttons around the jump button), `bars`, `toasts` and one `panel` (title, tabs, items, button; `closable: false` for no close X). A counter, button or action can carry an `icon` (one plain word, never drawn as text). Leave `hud` out for a world view with no UI and no touch controls. List only texts the game will have, then check the image: every listed text present and spelled right, no word or number that nobody listed.
  - Best style reference (`image_url`): a HUD-free Studio capture of the game's own place, greybox included, so the preview keeps the real world. A reference that shows a HUD leaks that HUD into the preview, and a widget nobody listed is a defect. `layout_reference` (a `make_ui` step `find` id with `has_layout`) is a weak and uneven hint: in 3 of 4 test images the model kept its own HUD positions and in one it followed the boxes (counts relayed by RoDesigner, 2026-11-13), so compare the preview with the reference by eye.
  - It is a concept, not a measurement (the result carries `concept_only: true`). No size or position in it is measured, so the built screen is still judged by the RoDesigner kit lint (KitLint, kit pack `lint`), the device sweep (`roblox-ui-layout` section 6) and `make_ui` step `compare` against one anchor.

**C. Concept trailer.** Free: a written storyboard (one line per shot) with greybox stills; with RoDesigner, one `make_map` step `film_scene` still per shot. A clip needs a video tool the user has connected (RoDesigner makes no video):
- Shot list first (format in `roblox-cinematics` section 4): hook = the clip-worthy moment, then the core action, the progression payoff, the twist or friends, title card; 3-6 s per shot.
- With a video tool, make the first 1-2 shots from the stills, show them, then the rest (one trailer was stopped after 2 shots as "too different from the game"). Pass each shot's motion as the prompt. For an image-to-video shot, compare frame 0 of the clip with its start image: some models dropped the start frame and still charged (seen 2026-11-04). 9:16 for Shorts or TikTok tests.
- Join the clips with `ffmpeg -f concat -safe 0 -i shots.txt -c copy trailer.mp4` when ffmpeg exists (re-encode if the clips differ); otherwise hand over the clips in order.
- Concept images and trailers do not show the real game. Never use them as store thumbnails, the store video or Roblox ads; those show real gameplay (`roblox-store-art-pack`, truthfulness). A generated screen preview (B) is a concept image too, however much it reads as a screenshot: never upload it as a thumbnail, icon or ad and never show it to anyone as real gameplay.

Say which route was used (free storyboard and greybox, RoDesigner, or another tool the user connected).

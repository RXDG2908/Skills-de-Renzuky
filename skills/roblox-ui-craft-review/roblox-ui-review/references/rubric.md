# Scoring rubric

Score each category 0 to 3. Mark a category N/A only when the game truly does not target it, and compute the percentage over what remains.

- **0** broken or absent
- **1** weak: a player would notice
- **2** solid: no real problems
- **3** excellent: specific to this game and hard to improve

| # | Category | 0 | 2 |
|---|---|---|---|
| 1 | Game identity | Could belong to any app | Material, color and shape clearly come from this game |
| 2 | Hierarchy | Everything competes | The key number and primary action are seen first |
| 3 | Layout and spacing | Overlaps, clipping, random offsets | One spacing scale, aligned edges, nothing in the way of play |
| 4 | Typography | Unreadable or chaotic | 2 families, 5 sizes or fewer, readable on a phone |
| 5 | Color and contrast | Unreadable or meaningless color | Tokens, one accent, contrast met, meaning not by color alone |
| 6 | Components and states | Dead or inconsistent controls | Shared components with pressed, disabled, busy, empty and error states |
| 7 | Phone | Unusable | Designed for touch: reachable, 44 px targets, clear of Roblox controls |
| 8 | Gamepad and keyboard | Cannot be operated | Selection, back, focus ring and prompts all work |
| 9 | Motion and feedback | None, or noise that delays | Immediate, short, honors Reduce Motion |
| 10 | Content and copy | Placeholders or filler | Real data, short verbs, helpful errors |
| 11 | Accessibility | Player settings ignored | Text size, transparency and motion settings respected |
| 12 | Code and safety | Client-trusted, leaking, monolithic | Server-authoritative, one-time connections, modular |

Maximum 36. SHIP needs 29 or more (80%). Under 20 (55%) is REDO.

## Evidence needed per category

| Category | Minimum evidence to score above 1 |
|---|---|
| 1 to 5 | A screenshot |
| 6 | Source or interaction |
| 7 | Phone-size screenshot or runtime audit at phone size |
| 8 | Real or exercised gamepad flow; code reading alone caps at 2 |
| 9 | Seen in a playtest, or code reading, capped at 2 |
| 10 to 12 | Source |

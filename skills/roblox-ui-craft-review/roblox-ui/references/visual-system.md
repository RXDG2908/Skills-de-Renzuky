# Visual system

All values live in one theme module (see [../assets/kit/Theme.luau](../assets/kit/Theme.luau)). Sizes here are **design pixels** under a scaled root, about 1.0 scale on a landscape phone and in a 720p window.

## Hierarchy first

A player should find the most important number and action without reading everything. Get there with size, weight, contrast, position and space, in that order, before any effect. If everything is bright, large and outlined, nothing is.

## Type

### Scale

| Role | Design px | Use |
|---|---|---|
| display | 32 to 48 | Scores, timers, result headlines |
| title | 22 to 28 | Window titles, section heads |
| body | 16 to 18 | Buttons, rows, descriptions |
| caption | 14 to 15 | Metadata, units, hints |

Four roles, 5 sizes at most on one screen. Body text on a phone must render at 14 px or more.

### Families

Pick one display face and one body face. All of these ship with Roblox and load with `Font.fromName(name, weight)`:

| Family | Character |
|---|---|
| `BuilderSans` | Neutral, readable body face |
| `BuilderExtended` | Wide headlines |
| `Montserrat` | Geometric, sporty |
| `FredokaOne` | Round and friendly |
| `LuckiestGuy` | Loud cartoon headlines |
| `Bangers` | Comic shouts |
| `Oswald` | Condensed scoreboard numbers |
| `TitilliumWeb` | Competitive, technical |
| `Michroma` | Wide sci-fi labels |
| `RobotoMono`, `Inconsolata` | Terminal, camcorder |
| `SpecialElite` | Typewriter |
| `Merriweather` | Book, fantasy |
| `GrenzeGotisch` | Dark fantasy headings |
| `PermanentMarker` | Graffiti, handwritten notes |

Several display faces have a single weight and ignore the weight argument. Never set a display face below title size.

### Text sizing

- Prefer a fixed `TextSize` under a scaled root. Sibling labels stay consistent.
- Use `TextScaled` only where text must fit an uneven length (names, translated labels), always with `UITextSizeConstraint`.
- Observed in Studio: `UITextSizeConstraint` limits apply to real screen pixels even under a `UIScale`, while a plain `TextSize` is multiplied by the scale. Check small devices rather than assuming.
- `TextScaled` labels do **not** follow the player's Preferred Text Size setting. Fixed-size, wrapped or `AutomaticSize` text does.
- `TextFits` and `TextBounds` tell you what rendered. For text you have not shown yet, use `TextService:GetTextBoundsAsync`.

### Alignment

Left-align lists and paragraphs. Right-align columns of numbers. Center only short, single items.

## Color

### Roles

`surface`, `surfaceRaised`, `line`, `text`, `textMuted`, `accent`, `onAccent`, `positive`, `warning`, `danger`, `scrim`.

### Deriving them

1. **Surface:** a dark or light value from a dominant material in the world, desaturated.
2. **Text:** near-white or near-black leaning toward the surface hue.
3. **Accent:** the color the player already reads as "yours" or "go". It must stay visible against the largest world colors.
4. **Semantic:** positive, warning and danger differ in lightness as well as hue.

Roughly 70% surface, 20% text and lines, 10% accent.

### Contrast

```luau
local function luminance(color: Color3): number
	local function linear(v: number): number
		return if v <= 0.04045 then v / 12.92 else ((v + 0.055) / 1.055) ^ 2.4
	end
	return 0.2126 * linear(color.R) + 0.7152 * linear(color.G) + 0.0722 * linear(color.B)
end

local function contrast(a: Color3, b: Color3): number
	local x, y = luminance(a), luminance(b)
	return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05)
end
```

Text needs 4.5:1, large text and icons 3:1. Over the 3D world there is no fixed background, so give text a backing or stroke and look at it over the brightest and darkest places.

### Rarity and teams

Pair every color with a word, icon or shape. Order rarity by lightness as well as hue so it still reads in grayscale.

## Spacing and alignment

- One scale: 4, 8, 12, 16, 24, 32, 48.
- Space inside a group is smaller than space between groups. This alone does most of the work of cards.
- Panel padding is at least as large as the gap between its items.
- One left edge per panel. Align icons to text optically, not just mathematically.
- Use `UIPadding` with a layout object. Never a stack of empty frames as spacers.

## Shape

Choose one language and keep it:

| Language | Radius | Fits |
|---|---|---|
| Sharp | 0 to 2 | Competitive, military, horror |
| Soft | 6 to 8 | Social, general |
| Chunky | 10 to 14, with a lip | Cartoon, simulator |

**Concentric corners:** inner radius = outer radius minus the padding between them (never below 0). Equal radii at two nesting levels look wrong.

Newer `UICorner` properties set each corner separately, which allows tabs and cut shapes without image assets.

## Depth

Pick **one** system for the whole game.

| System | How | Feel |
|---|---|---|
| Lines | 1 to 2 px dividers and borders | Flat, precise |
| Lip | Darker frame offset 4 to 6 px below; face sinks on press | Physical, cartoon |
| Shadow | 9-slice shadow image, or `UIShadow` (check [api-notes.md](api-notes.md) first) | Layered, calm |
| Light | A restrained glow on active elements only | Only if the world glows |

## Icons

- One family: same outline weight, fill style and camera angle.
- Monochrome sets: upload white on transparent and tint with `ImageColor3`.
- Items from the game: render each once (Studio or Blender) and upload. Use a `ViewportFrame` only when it must show live state, such as an equipped skin.
- Display sizes 20, 24, 32, 48. Upload around twice the display size. `ScaleType = Fit`.
- Images must be usable by the experience's owner. An image uploaded by a user into a group game can appear blank to others until permission is granted.

## Textures and 9-slice

- `ScaleType = Slice` with `SliceCenter` keeps corners crisp at any size; `SliceScale` adjusts density.
- Patterns: `ScaleType = Tile` with an offset `TileSize`, high transparency. A texture supports a surface; it should not be the first thing noticed.

## Numbers and words

- Abbreviate large values and **truncate, never round up** (999,999 is `999.9K`, not `1M`). A wallet must not show money the player does not have.
- Timers: `1:05`, `1:02:03`.
- Show units and direction: `+25`, `-10 HP`, `x2`.
- Button labels: a verb, one or two words.
- Errors: what happened and what to do next.

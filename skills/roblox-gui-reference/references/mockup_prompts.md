# Mockup and asset prompts

Write one `<SCREEN>` description and reuse it **word for word** in every prompt. It should name the screen's purpose,
every element (header, tabs, item cards with what's on them, currency display, close button, and so on), the texts
exactly as they should appear, the style (cartoon or realistic, flat or glossy, rounded or sharp, color palette), and the
game's theme. Exact text matters, because it's what gets typed into the TextLabels.

## desktop.png (generate first)
```
Roblox game UI mockup, full 1920x1080 screenshot as a player sees it: <SCREEN>.
The UI sits over a softly blurred in-game background (dim, not distracting). Flat, clean, production-quality game UI,
crisp vector-like shapes, consistent corner radius and stroke thickness, readable bold font, exact texts as listed,
correct alignment and even spacing, no lorem ipsum, no watermark, no device frame, no mouse cursor.
Leave the top-left 60x60 px corner free for the Roblox menu button.
```

## phone.png (input: desktop.png)
```
The same Roblox game UI as the attached image (identical style, colors, icons, texts, components), adapted for a
LANDSCAPE PHONE screenshot, 2.16:1 aspect ratio (844x390): <SCREEN>.
Larger touch targets (buttons at least 44 px tall at that resolution), fewer columns if needed, nothing in the lower-left
quarter (thumbstick area) or the bottom-right corner (jump button), text still readable. Same flat style, no device frame.
```

## states.png (input: desktop.png)
```
UI component state sheet for the same Roblox game UI as the attached image (identical style): a grid on a plain dark
grey background. Rows: each interactive component of <SCREEN> (list them). Columns: NORMAL, HOVER, PRESSED, DISABLED,
GAMEPAD-SELECTED (with a clear selection outline). Add a row for the screen's EMPTY state and LOADING state if it has
them. Each cell is labelled underneath in small plain text. Same flat production style.
```

## portrait.png (only if the game allows portrait; input: desktop.png and phone.png)
```
The same Roblox game UI as the attached images, adapted for a PORTRAIT phone screenshot (390x844): stacked layout,
large touch targets, identical style, colors, icons and texts. No device frame.
```

## Single assets (Gemini web, Nano Banana 3, one chat per asset)
- Icon: "<icon subject> icon for the <SCREEN> UI, same style as the attached mockup: <style words>, centered, flat magenta background (keyed out later), no text".
- Button skin: "empty button background, no text, <color>, <style>, for 9-slice scaling (flat center, detail only on the edges), flat magenta background (keyed out later)".
- Panel or frame: "empty window frame, no text, <style>, ornament only on the border so it can be 9-sliced, flat magenta background (keyed out later)".
Always attach the mockup (or approved assets) as input images. Never bake text into a button or panel image.
Text is a TextLabel on top.

## Consistency review (required)
Make a checklist from desktop.png (every element, text, icon and color). Check phone.png and states.png against it.
Regenerate any image that drops, adds or restyles something. Never "average" mockups that contradict each other while building.

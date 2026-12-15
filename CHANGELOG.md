# Changelog

## 1.0.1

- Fix: raw colour codes (`|cffRRGGBB...|r`) are now rendered as colour in the
  note display instead of being shown literally (old clients returned editbox
  text with doubled pipes).
- New: a colour quick-insert bar in the editor — click a swatch to wrap a
  `|cff..|r` colour around the caret and start typing inside it.

## 1.0.0

Initial release.

- Shared **text raid note** with a note library and live preview.
- MRT‑style markup: raid markers, spell / texture icons, `{time:}` countdowns, player /
  class / role / group filters, preset colours and raw colour codes.
- **Raid‑marker quick bar** above the edit box (click to insert a token at the cursor).
- **Visual Note** whiteboard: markers, text, lines, arrows, rectangles, circles, freehand,
  colour picker, grid / blank / custom‑texture backgrounds (normalised coordinates).
- **Standalone sync** for notes and scenes (compressed + chunked; not MRT‑compatible).
- **Pull timer** feeding `{time:}` countdowns.
- **Settings panel** with scale / opacity / font / size, class colours, auto‑show in combat,
  sync rules, minimap toggle and custom **keybinds**.
- **ElvUI‑style skin** (flat dark + purple accents).
- Localisation: German, English, French, Spanish, Russian.

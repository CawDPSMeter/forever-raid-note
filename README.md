# Forever Raid Note

A lightweight, standalone raid note addon for the **Forever** WoW server — a clean‑room
alternative to Method Raid Tools' *Raid Note* and *Visual Note*, without MRT's bloat.

Edit a shared text note, drop raid markers / spell icons / live `{time}` countdowns, draw a
quick strategy whiteboard, and sync both to your group with one click.

> Internally the addon folder is `RaidNote` and the slash command is `/rn`. The displayed
> name is *Forever Raid Note*.

## Features

- **Text raid note** with a note library (create / rename / delete, live preview).
- **Markup tokens** (MRT‑style):
  - `{rt1}`..`{rt8}` or `{star} {circle} {diamond} {triangle} {moon} {square} {cross} {skull}`
  - `{spell:17}` spell icon · `{icon:Interface/Icons/...}` any texture
  - `{time:2:45}` live countdown after the pull · `{self}` your name
  - target filters: `{p:Name}` players, `{c:Mage}` classes, `{T}{H}{D}` roles, `{g2}` groups
  - preset colours `{0}`..`{9}` and raw `|cffff0000red|r`
- **Raid‑marker quick bar** above the edit box — click to insert a token at the cursor.
- **Visual Note** whiteboard — markers, text, lines, arrows, rectangles, circles, freehand,
  colour picker and grid / blank / custom‑texture backgrounds (normalised coordinates, so it
  looks identical for everyone).
- **Standalone sync** — notes and scenes sync between *Forever Raid Note* users (compressed,
  chunked). It does **not** use MRT's wire format.
- **Pull timer** drives `{time:}` countdowns (`/rn pull <sec>`).
- **Settings panel** (`/rn config`) — scale, opacity, font size, size, class colours,
  auto‑show in combat, sync rules, minimap button, and **custom keybinds**.
- **ElvUI‑style skin** (flat dark + purple accents) and **localisation** in
  German, English, French, Spanish and Russian.

## Installation

Copy the `RaidNote` folder into `Interface/AddOns/`, or install via the CurseForge app.

## Usage

| Open | How |
|------|-----|
| Editor | `/rn` · minimap left‑click · "Edit note" button |
| Note display | `/rn show` / `/rn toggle` · minimap right‑click |
| Visual Note | `/rn vis` · Shift + minimap · "Visual Note" button |
| Settings | `/rn config` · Ctrl + minimap · "Settings" button |

Slash: `/rn` · `/rn vis` · `/rn config` · `/rn send` · `/rn request` · `/rn toggle` ·
`/rn lock` · `/rn pull <sec>`

Keybinds for *Toggle display*, *Edit note* and *Send to raid* are set in the Settings panel
(left‑click a field, press the key; right‑click clears).

## Bundled libraries

- [LibStub](https://www.wowace.com/projects/libstub) — public domain.
- [LibDeflate](https://github.com/SafeteeWoW/LibDeflate) — GPLv3 (used for sync compression),
  included unmodified under `Libs/LibDeflate/` with its own licence.

## Licence

The addon's own code is released under the MIT licence (see `LICENSE`). Bundled libraries keep
their respective licences.

This is an independent, clean‑room implementation. It is not affiliated with or derived from
Method Raid Tools' source code.

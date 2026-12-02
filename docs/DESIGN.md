# jake.sidebar design guide

This is the design language, UI guide and layout guide for the sidebar. The
[README](../README.md#design-philosophy) explains *why* the desktop is shaped the
way it is. This guide covers *how* to build things that fit it: tokens,
components, layout rules and motion. The numbers come from `Sidebar.qml`, so if
you change one there, change it here too.

Two companions:
- **[components.html](components.html)** draws every control in each of its
  states (rest, hover, on, disabled, focused) at real size. Open it in a browser
  next to this guide.
- **[widget-template/](widget-template/)** is the starter for a new widget: the
  tokens declared once, a caption, a figure with its unit and a switch.

**Contents:**
1. [Design language](#1-design-language)
2. [Foundations: color, type, space, shape](#2-foundations)
3. [Layout guide](#3-layout-guide)
4. [Components](#4-components)
5. [Motion](#5-motion)
6. [Writing](#6-writing)
7. [Checklist for new UI](#7-checklist-for-new-ui)

---

## 1. Design language

Five principles. When two of them conflict, the earlier one wins.

| Principle | In practice |
| --- | --- |
| **One column** | Everything lives in the left panel: menu, settings, notifications, widgets. Nothing opens in the middle of the screen except the overview. New UI goes *in* the column or *over* it, never beside it. |
| **The rest is for apps** | Everything beside the panel belongs to your apps: one at full size by default, or several side by side (windows of the same app, Shift+click or drag-and-drop). The panel never covers an app unless asked to: auto-hide, quick settings and the overview are the only exceptions. A fullscreen app takes the whole monitor, panel included; tap Super to bring the panel back over it with the overview. |
| **Words first** | Apps and settings are listed by name. An icon supports a label and never replaces it (exceptions: the bottom row and tray, where space is tight and the icons are standard). |
| **Two levels of contrast** | Content is bright (`foreground`) and everything about it is dim (`dim`). Colour is not used for hierarchy. The one accent (`urgent`) means "this needs you" or "this is the current one". |
| **Calm** | Nothing moves unless you act. Each change gets one motion, in one direction, and it explains where something came from or went. |

### What it is not

- **Not a dock.** Rows are full-width text, not icon tiles.
- **Not a dashboard.** Values are plain figures with a unit, not gauges or rings
  (except small bars where a trend reads faster).
- **Not themed separately.** It takes its colours and font from Omarchy's
  current theme, so a theme switch restyles it without any work here.

---

## 2. Foundations

### Color

The palette has five tokens, all taken from the active Omarchy theme. Don't use
hex values in components.

| Token | Source | Use |
| --- | --- | --- |
| `foreground` | `Commons.Color.bar.text` | Primary content: the time, values, app names, the switch track when on, the Save button, the frame of the section being edited |
| `dim` | `foreground` at 55% | Labels, units, captions, hints, inactive items, chevrons, a focused input's outline, focus rings |
| `faint` | `foreground` at 12% | Dividers, outlines of controls at rest, the focused app row, resting edit-mode corner ticks |
| `background` | `Commons.Color.bar.background` | Panel fill; text on a `foreground` fill (Save, the edited section's name tab); the switch knob when on |
| `urgent` | `Commons.Color.bar.active` | The theme accent: focused-app bar, drop targets, destructive hover ("forget", ✕), muted labels |

**Surface tints.** A surface is `foreground` at a low alpha laid over the
panel. In `Sidebar.qml` write it as `root.tint(a)`. Use only these steps:

| Alpha | Use |
| --- | --- |
| 0.05 | Resting surface: footer buttons |
| 0.06 | Hover: a row, a header, a segment, a stepper button, an input, a button |
| 0.12 | Selected: the current segment, the picked data-point chip; hover on footer buttons; `faint` |
| 0.16 | Tracks: inactive slider track, switch track when off; a stepper button at its limit |
| 0.18 | Accent wash (`urgent` at 0.18): spring-loaded drop target, update available |

**Panel background.** `general.background` is `solid` (opaque) or `glass`
(80% opacity). When the panel is styled like a window (*Apply to: sidebar/both*),
it is inset by Hyprland's gap and uses the theme's window border colours.

### Typography

There is one family, the theme's monospace font (`Style.font.family`, exposed as
`root.fontFamily`). Being monospaced means figures line up and don't jump as
they change, so don't add a second family.

| Role | Size (px) | Weight | Colour | Example |
| --- | --- | --- | --- | --- |
| Display | 30 | Light | foreground | Clock |
| Figure | 22 | Bold | foreground | Network rate |
| Title | 14 | Bold | foreground | Reserved for an overlay's own title (not used in the panel today) |
| Heading | 12 | Regular; Bold when open | foreground | Settings section header |
| Body | 11 | Regular | foreground / dim | App name, switch label, choice row |
| Small | 10 | Regular | dim | Status text, hints, button labels, "Nothing is playing" |
| Caption | 9 | Regular, **UPPERCASE**, letter-spacing 1 | dim (foreground for the panel's mode: `EDIT SIDEBAR`) | `OUTPUT`, `POWER MODE`, `LAYOUT` |
| Micro | 8 | Regular | dim | Labels under icon buttons (Lock, Sleep…) |

Rules:
- **Bold is for state, not for decoration.** Use it for an open section, a
  selected segment or something that needs attention ("Update rice · 3 new").
- **Captions are the only uppercase text.** Everything else is sentence case.
- Write units in `dim` next to a `foreground` value, either as separate Text
  items or with a small gap: `44` `%`, `13` `Kbps`.
- Always use `textFormat: Text.PlainText` for text that comes from outside
  (window titles, SSIDs, device names).

### Spacing

Spacing comes from a 2-px base. These are the steps the code uses:

| Step | Use |
| --- | --- |
| 2 | Between settings section headers; tight icon rows |
| 4 | Row + trailing action; a stacked Segmented under its label |
| 6 | Between rows in the edit settings box; between footer buttons |
| 8 | Label to control inside a row; chips; lines of the edit header |
| 10 | Icon to label in a header or app row; between rows in a `SectionBody` |
| 12 | Edit settings box padding; `SectionBody` side padding |
| 14 | **Between panel sections** (the main column); app-row left inset |
| 16 | Panel content inset from its edges (top, left, right) |

### Shape

| Radius | Use |
| --- | --- |
| 0 | Edit mode: the edited section's frame and the floating settings box |
| 1–3 | Indicators: focus bar (3×18), running dot (5×5), slider track (4 high) |
| 4 | Small controls: `Segmented`, `StepRow`, inputs (`InputBox`), `Btn` |
| 6 | Rows: app rows, section headers, footer buttons, choice tiles, a row's hover fill |
| 8 | Containers and pills: `SectionBody`, switch track |

Dividers are 1 px `faint`. Outlines are 1 px `faint` at rest, `dim` on a
focused input or a hovered button. Keyboard focus draws a 1 px `dim` ring 3 px
outside the control.

### Control heights

| Height | Control |
| --- | --- |
| 36 (30 compact) + 4 with hints | App row (`root.rowH`) |
| 34 | Settings section header (26 when open) |
| 30 | Choice row (radio); 24 as a plain action row |
| 28 | `SwitchRow`, `StepRow`, footer button |
| 26 | `InputBox` (every text field), menu link row |
| 24 | `Segmented` (per line of options), `Btn`, slider row, link row |
| 22 | Stepper buttons (22×22) |
| 16 | Switch track (30 wide); knob 12 |

---

## 3. Layout guide

### The frame

```
┌─────────────── screen ────────────────────────────────┐
│┌── panel ──┐┌───────────── the app ──────────────────┐│
││ 16 inset  ││                                        ││
││ clock     ││                                        ││
││ system    ││     one app, full size                 ││
││ workspaces││     (tiles only with its own windows   ││
││ search    ││      or after Shift+click)             ││
││ apps ↕    ││                                        ││
││ …widgets  ││                                        ││
││───────────││                                        ││
││ bottom row││                                        ││
│└───────────┘└────────────────────────────────────────┘│
└───────────────────────────────────────────────────────┘
```

- **Width:** 280 by default. Drag the panel's right edge to resize it between
  220 and 400, in steps of 10. The width is remembered per resolution.
- **Exclusive zone:** the panel reserves its width, so windows never go under
  it. With auto-hide it tucks into a **4 px edge**: in *float* mode it slides
  over the app, and in *push* mode the app makes room.
- **Content inset:** 16 px on the top, left and right and 10 px on the bottom,
  plus the window gap and border when the panel is styled like a window.
- **One panel per monitor.** The menu, quick settings and the overview open on
  the monitor you're using.

### Section order

Sections sit on a grid in the main column (everything between the top inset
and the bottom row), top to bottom in `order`, with **14 px** between them
across and down. The default order goes from glance to act:

1. **clock** — the time (Display type) and the date (dim)
2. **system** — CPU, memory, disk, GPU and temperature as figures, plus network rates
3. **workspaces** — numbered chips
4. **search** — the entry to the Super+Space menu, which types in place
5. **apps** — pinned apps, then running ones; this is the only section that grows to fill the space
6. **widgets** — Omarchy plugins and panels placed as sections (e.g. agents)
7. **bottom** — the settings gear on the left; plugin icons or workspace chips
   on the right (*Edit sidebar › Bottom row › Right side*); pinned to the bottom edge
8. **media / notifications** — appear when there's something to show

The order, visibility, places and per-section options live in
`~/.config/omarchy/sidebar-settings.json` (`order`, `extras`, `grid`,
per-section keys) and are edited in place with *Edit sidebar*.

Rules:
- **The grid.** The main column is **2 columns** wide with **20 px row units**
  by default; the 14 px section gap is the gutter between cells, across and
  down. *Edit sidebar › Sidebar › Grid* sets 1–4 columns (`grid.cols`) and can
  split the column's height into a number of rows instead (`grid.rows`). A
  section *n* rows tall is drawn *n* × unit − 14 px, so its gutter is part of
  its rows and cells line up across columns. The helpers are in `GridModel.js`
  (tested by `node test/grid.test.js`).
- **A section's place.** Each section saves `col` (0 to columns − 1), `colSpan`
  (1 to columns; all of them if unset) and, once given a height, `rowSpan`.
  Sections are placed in `order`, each in its own columns, in the first rows
  that are free without going back before the section ahead of it, so the
  column still reads top to bottom, left to right. Nothing overlaps.
- **Side by side.** Two one-column sections in columns 0 and 1 of the same row
  sit side by side, each half the width minus the gutter. Their content reflows
  to that width, following the section's `fit` (`squeeze` / `shrink`). A widget
  that can't go that narrow says so with `sidebarMinWidth` (px); *+ Add section*
  then gives it the full width.
- **Height.** Without a `rowSpan` a section fits its content, rounded up to
  whole rows. A `rowSpan` (set by dragging its bottom edge, or *Height › set*)
  is always that tall and scrolls whatever doesn't fit inside the section.
- **Only one section flexes.** The app list takes the leftover height and
  scrolls. It always spans every column and has no row handle. The **bottom
  row** stays pinned to the bottom edge, full width, one fixed row.
- **Narrow panels stack.** Below 260 px (or when a column would be under 56 px)
  sections show full width, stacked in `order`, without changing what's saved;
  widening the panel brings the columns back.
- **Arranging.** In *Edit sidebar* each section has a handle on its bottom edge
  (rows) and its inner side edge (columns: the right edge, or the left one for a
  section ending in the last column). Handles snap to whole cells, with a live
  outline and a *columns × rows* badge, and save on release. Dragging a
  section's body moves it: the blue dashed cell is where it lands, and the
  others move aside. Dropped on a section as wide as it, the two trade places.
  *+ Add section* puts the new section in the first free spot that fits its
  content (half width if it can), tagged **NEW** until the next edit. *Undo*
  and *Cancel* take any of it back. Inside a section, a row may still split into
  columns of its own (e.g. stats, network down/up).
- **Settings from before the grid** are migrated as they load: every section
  spans both columns (an old part-width `span` of half or less becomes one
  column), a *fixed* or *up to* height becomes the `rowSpan` that's at least as
  tall (at most 19 px taller), *fit content* stays content-fit, and the old
  `height` / `heightPx` / `maxH` / `span` keys are no longer written.
- **A section has no title by default.** Its content is its title, e.g. the
  time or the app list. Widgets may show a caption (`title: true`).
- **What a widget can tell the sidebar.** A plugin's panel shown as a section
  can set `tightInSidebar: true` (no popup padding), `sidebarTitle` (its
  caption, e.g. the view it shows) and `sidebarNote` (a dim note on the
  caption's right, e.g. `5 online`). If it declares `sidebarShown` and
  `sidebarTitled`, the sidebar keeps them up to date: poll only while
  `sidebarShown`, and draw your own note when not `sidebarTitled`. Manifest
  options of type `string` get a text field (`secret: true` hides all but the
  last 4 characters), and `shared: true` options are entered once for every
  section of that widget (`allowMultiple: true` lets it be added more than once).

### Overlays on the panel

Some UI covers the panel instead of opening beside it, anchored to where it was
summoned from:

| Overlay | Anchored to | Size |
| --- | --- | --- |
| Quick settings | Bottom (over the gear) | Content height, up to the panel's height; scrolls beyond |
| Menu / search results | The search field | Fills down to the bottom row |
| Tray menu, calendar, dock panels | The item that opened it | Content height |
| Notifications | Top | Stack, newest first |
| Add section picker (edit mode) | Under the edit header | Fills down to the bottom of the column |

**Edit mode** follows the same rule as everything else: it happens in the column.
A header with *Cancel*, *Save*, *+ Add section*, *Undo* and *Sidebar* sits at the
top of the panel. Each section gets corner ticks, and clicking one opens its
settings in a box that floats over the column, so the section itself never moves:
under it when there's room, above it when there isn't, along the bottom as a last
resort. The box is at most 420 px tall and scrolls inside. One is open at a time.
*Sidebar* opens the whole sidebar's settings the same way, under the header.
Segmented rows that don't fit the column's width put their options under their
label. How each piece looks is in [Edit mode](#edit-mode).

Overlay surfaces use the panel's own fill (`background`, opaque under glass),
so they read as part of the panel rather than as a popup over it. A 1 px
`faint` line marks the top edge of a bottom-anchored overlay.

### Quick settings layout

Quick settings is an **accordion**: one list of section headers, with only one
section open at a time, and **every control lives inside its open section**.
There are no detail pages and no "more ›" links to settings that could be shown
in place. Links are only for leaving the panel's scope (e.g. *Theme &
background* opens the menu).

```
 ⌂  Network                Ethernet  ›     ← SectionHeader (34)
╭╌ ⌂ Sound ˅ ╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌ 44% ╌╌╮     ← open: the header sits on the box's edge
┆ OUT  ━━━━━━━━●───────────   44%    ┆     ← SliderRow
┆ MIC  ━━━━━━━━━●──────────   47%    ┆
┆ OUTPUT ───────────────────────     ┆     ← Caption
┆ ┌ USB Audio ─────────────────┐     ┆     ← ChoiceRow (selected: 2 px foreground)
┆ ┌ MPG 274U ──────────────────┐     ┆
┆ APPS ─────────────────────────     ┆
┆ Nothing is playing                 ┆     ← empty state, Small/dim
╰╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╌╯     ← SectionBody (dashed, r8)
 ⌨  Keyboard & input                 ›     ← Omarchy's Setup entries, each in
 ★  Default apps              Firefox  ›        the tab it belongs to (links:
 ⚙  System                           ›        › submenu, ↗ opens/runs)
 ⌂  Power                Performance  ›
 [        ✓ Rice up to date        ]         ← footer button (28)
```

Order inside a body: **master switch → status line → captioned groups → link**.
The *Sidebar* row doesn't expand: it opens *Edit sidebar* (its status reads "N hidden · Edit").
Each caption names the group below it. A group that would be empty shows a
one-line dim empty state instead of disappearing (e.g. "Looking for devices…").

Work that costs something follows the open section: Wi-Fi scanning, Bluetooth
discovery and the DNS and display polls run only while their section is open.

---

## 4. Components

These are all declared inline in `Sidebar.qml` as `component Name: …` and can be
used anywhere in the file. Reuse them rather than restyling one-offs: quick
settings, *Edit sidebar* and a widget's settings all use the same ones. See them
drawn in every state in [components.html](components.html).

| Component | Anatomy | Behaviour |
| --- | --- | --- |
| **SectionHeader** | icon (16 wide) · label (Heading) · status (Small, dim, ≤110 px, elided) · chevron `›`/`˅` | Click toggles the section (`root.toggleSection`); hover 0.06 when closed. Open, it shrinks to 26 and sits on the `SectionBody`'s top edge as its label (label bold) |
| **SectionBody** | 1 px dashed outline (`foreground` at 0.3, dash 4/3), r8; padding 12 sides, 22 top (under the header), 14 bottom; 10 between rows | Holds rows; never nested |
| **SwitchRow** | label (Body) · optional hint (9, dim) · `Toggle` | On/off, everywhere. See [Controls](#controls) |
| **Toggle** | The pill on its own, 30×16 | Used where a row already has its own label (display on/off) |
| **Segmented** | label (Body) · one hairline group of options | One of 2–4 options (power mode, DNS, height, style). See [Controls](#controls) |
| **StepRow** | label (Body) · `− │ value unit │ +` | A number in steps (height, refresh, text size). See [Controls](#controls) |
| **InputBox** | 26 high box; you put a `TextInput` and a placeholder inside | Every text field: `FieldRow` (label left), `OptField` (label above), add-section search, profile name. See [Controls](#controls) |
| **FieldRow** | label (Small, dim, 44 wide) · `InputBox` | Quick settings fields. Click to type, Enter saves, Esc cancels |
| **OptField** | label (Body) above · `InputBox` · optional description (Small, dim) | A widget's `string` option in the editor. Saves as you type, Esc restores; `secret` shows only the last 4 characters |
| **Btn** | Small label, 24 high, r4 | Cancel / Save. See [Buttons](#buttons) |
| **SliderRow** | label (Body, 76 wide; tap to mute, `urgent` when muted) · 4 px track (0.16 / `foreground`) · 12 px knob · % or "mute" (Body, bold) | Click, drag or scroll (±5%) |
| **ChoiceRow** | label (Body) · hint (9, dim) in an outlined tile, 30 high, r6 | One-of-many lists (outputs, networks, devices). Rest: 1 px `faint`, label dim. Selected: 2 px `foreground` outline, label bold and bright. Hover 0.06. With `radio: false` it's a plain 24 px action row |
| **Caption** | Caption type · a 1 px `faint` hairline to the right edge · 4 px top margin | Names the group below it, in quick settings and in the editor |
| **LinkRow** | Small dim text + ` ›` | Only for leaving the panel's scope |
| **App row** | dot or bar indicator · optional 18 px icon · name (Body) · optional hint line | See the states below |

### Controls

Every control here uses the same states: **hover** fills at 0.06 and brightens
text to `foreground`; **disabled** (`enabled: false`) drops the whole control to
35% opacity and stops it responding; **keyboard focus** (Tab) draws a 1 px `dim`
ring 3 px outside the control.

**SwitchRow** (`label`, `hint`, `on`, `toggled(value)`)
- 28 high. The whole row is the hit area; hovering fills it at 0.06 (r6, reaching
  6 px past the label on both sides) and brightens the knob.
- Track 30×16, r8. Off: 0.16. On: `foreground`.
- Knob 12 px, 2 px from the track's end. Off: `dim` (`foreground` on hover). On:
  `background`.
- The knob slides and the track recolours in **120 ms** (`Style.duration(120)`,
  OutCubic).
- `toggled(value)` passes the new state, so a setting is one line:
  `onToggled: function(v) { root.setSetting("clock", "date", v) }`.
- Space or Enter toggles it when focused.

**Segmented** (`label`, `options: [[value, text], …]`, `current`, `picked(value)`)
- One group: 1 px `faint` outline, r4, 24 high, 1 px `faint` dividers between
  options. Each option is its text (Body) plus 8 px either side.
- Rest: text `dim`. Hover: 0.06, text `foreground`. Selected: 0.12, text
  `foreground` and bold. (A solid fill is kept for Save, the one primary action.)
- In line with the label, right-aligned, when both fit. When they don't, the
  group goes under the label (4 px gap) at full width and the options split it
  equally; if even that is too narrow they wrap onto more 24 px lines.
- Left / Right picks the previous / next option when focused.

**StepRow** (`label`, `value`, `step`, `min`, `max`, `suffix`, `changed(value)`)
- 28 high. The control is one group like Segmented: 1 px `faint` outline, r4,
  24 high: `−` button │ value │ `+` button.
- Buttons are 22×22 hit targets, glyph 12 px `dim`; hover fills the button at
  0.06 and turns the glyph `foreground`. At `min` / `max` that button's glyph
  fades to 0.16 and it stops responding.
- The value cell is at least 58 wide with `faint` dividers either side: the
  number in Body `foreground`, the `suffix` (" px", " s", "×") in Body `dim`.
- Arrow keys step it when focused.

**InputBox** (`focused`)
- 26 high, r4, 1 px outline: `faint` at rest, `dim` while typing. Hover fills
  0.06 (not while typing). I-beam cursor.
- Inside: the text at 8 px from each side, Body `foreground`. Placeholder: 10 px
  `dim`.
- `FieldRow` puts the label on the left (quick settings); `OptField` puts it
  above (the editor). The box is the same in both.

### Edit mode

*Edit sidebar* uses only the five tokens and the alpha steps.

| Piece | Look |
| --- | --- |
| **Header** | `EDIT SIDEBAR` as a Caption in `foreground`, then *Cancel* and *Save* (`Btn`). Below it, Body links: *+ Add section* and *Undo* on the left (Undo fades to 35% while there's nothing to undo), *Sidebar ›* on the right; `foreground` and bold while open. A 1 px `faint` divider under it. 8 between lines |
| **Section, resting** | 8 px corner ticks, 1 px `faint`. No name |
| **Section, hovered** | Ticks turn `dim`; the name (Caption type, `foreground`) shows just above the top-left corner, and the remove ✕ above the top-right (15×13, r2, `dim` outline; `urgent` fill on hover) |
| **Section, being edited** | A square 1 px `foreground` frame, no fill. A name tab above its top-left corner: `foreground` fill, `background` bold Caption text, "NAME · EDITING". Trim handles on the top and bottom edges |
| **Section, hidden / dragged** | Its name stays shown ("· HIDDEN", "· RELEASE TO REMOVE"); dragged it's 85% opaque (45% over the remove edge). While one section is being edited, the others drop to 35% |
| **Settings box** | Square (r0), the panel's opaque `background`, 1 px `faint` outline with a 1 px `foreground` top edge, so it hangs from the section. Header: the section's name (Caption, `foreground`, bold) with *Cancel* / *Save*, then a `faint` divider. Body padding 12, 6 between rows. Built only from `Caption`, `SwitchRow`, `Segmented`, `StepRow`, `OptField` and Small dim help text |

### App row states

| State | Look |
| --- | --- |
| Not running (pinned) | Name dim, icon 70% |
| Running | 5 px `dim` dot on the left edge |
| All windows minimized | Hollow dot (1 px `dim` ring) |
| Focused | `faint` row fill, plus a **3×18 `urgent` bar** on the edge (indicator = bar) |
| Hover | 0.06 fill |
| Drop target (drag) | `urgent` at 0.18 |
| Several windows | Expands to list each window (30 px rows) |

The focused app is the **only** accented row on the panel. Don't add another
highlight that competes with it.

### Buttons

- **Btn** (*Cancel*, *Save*): 24 high, r4, Small label with 10 px either side.
  Plain: 1 px `faint` outline, label `dim`; hover 0.06, outline `dim`, label
  `foreground`. `primary: true` (*Save*): `foreground` fill, `background` bold
  label, 80% opacity on hover. Save is the only solid-filled control on screen.
- **Footer button** (*Update*): 28 high, r6,
  0.05 rest, 0.12 hover (`urgent` at 0.18 when updates are ready), small icon +
  Small label, centred, full width.
- **Icon buttons** (power actions): 40 high, glyph 13 over a Micro label, no
  outline, 0.12 hover.
- **Destructive actions** ("forget"): dim text that turns `urgent` on hover,
  with no confirmation for reversible things.

---

## 5. Motion

All motion starts from or ends at the panel. One change gets one movement.

| What | Motion | Timing |
| --- | --- | --- |
| A new app opens | Slides in from the left (out of the panel) | Hyprland `windowsIn`, 410 ms, easeOutQuint |
| The previous app leaves / is minimized | Slides out to the left, behind the panel, then hides | `windowsOut`, 250 ms, easeInOutCubic |
| Restoring a minimized app | Slides in from where it was parked, off the left edge | follows `windowsMove` |
| Panel tuck / untuck (auto-hide) | Slides the panel by its width minus 4 px | same duration and curve as Hyprland's window move (`root.winAnimMs`, `winAnimCurve`), so the panel and windows move together |
| Panel over a fullscreen app | Slides in with the overview; slides out after it closes | 220 ms, InCubic |
| Overview | Previews zoom out from their windows into the grid while the backdrop fades | 280 ms, `Style.easeOut` |
| Switch knob, small state changes | Position change (the switch track recolours alongside) | 120 ms, OutCubic |
| Quick settings / notifications | Slide over the panel from their anchor edge | — |

Rules:
- **Use `Style.duration(ms)` for every duration**, so Omarchy's global
  animation speed (and "animations off") applies.
- **Tie panel motion to Hyprland's** timing by reading `hyprctl animations`
  (`animProc`) instead of hard-coding it, so windows and panel never drift
  apart.
- **Nothing loops or idles.** Spinners appear only while work is happening
  (the update check).
- **Don't fade text in and out to show a state change.** Swap it.

---

## 6. Writing

- **Sentence case** everywhere ("Do not disturb", "Stay awake"). Only Captions
  are uppercase.
- **Short labels, plain words.** Use "Saver / Balanced / Performance", not
  "Power-saving profile".
- **Status says the state, not the setting**: "44%", "Ethernet", "2 hidden",
  "Silenced".
- **Empty states say what to do or what's happening**: "Turn Bluetooth on to
  scan", "Nothing is playing".
- **Ellipsis for ongoing work**: "Checking for updates…", "Updating…".
- Use `·` (middle dot) to join facts in one line: "4K · 160 Hz", "Update rice ·
  3 new".

---

## 7. Checklist for new UI

Before adding a section, setting or overlay:

- [ ] It lives in the column (or over it), not in a new window or popup.
- [ ] Its colours come from the five tokens and the alpha steps, with no hex
      values.
- [ ] It uses the type scale, and captions are the only uppercase text.
- [ ] It reuses `SectionHeader`, `SwitchRow`, `SliderRow`, `ChoiceRow`,
      `Segmented` and `Caption` where they fit.
- [ ] Every setting uses `SwitchRow` (on/off), `Segmented` (one of 2–4),
      `StepRow` (a number) or the shared field (`InputBox` via `FieldRow` /
      `OptField`). Never one-off text controls like underlined "on / off" or
      bare `−` `+` glyphs.
- [ ] Each control was checked against [components.html](components.html) in
      every state it has: rest, hover, on, disabled, focused.
- [ ] A new widget starts from [widget-template/](widget-template/): its tokens
      are declared once at the top, with no `Qt.rgba` or colour anywhere else.
- [ ] Settings are editable where they're shown, with no detail page and no
      "more ›" link for something that fits in the section.
- [ ] Only the app list flexes. Anything else sits on the grid: it fits its
      content in whole rows, or has a set rowSpan and scrolls inside. It
      reflows to half width (or says `sidebarMinWidth`).
- [ ] Polling or scanning runs only while the thing is visible.
- [ ] Motion uses `Style.duration` and comes from or goes to the panel.
- [ ] Outside text uses `Text.PlainText` and elides.
- [ ] It works at 220 px width and on a second monitor.

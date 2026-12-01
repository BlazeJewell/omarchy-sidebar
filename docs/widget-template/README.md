# Widget template

The starting point for a new jake.sidebar widget. It shows memory in use as a
caption, a figure with its unit and a bar, and a switch, and it already follows
[DESIGN.md](../DESIGN.md).

## Start a widget

1. Copy this folder to the repo root under the widget's name, e.g. `cp -r
   docs/widget-template weather`, and add the name to the section widgets
   that `setup.sh` links in (`for name in audio-meter steam …`).
2. Rename the id `jake.example` in `manifest.json` and in `moduleName` /
   `ipcTarget` in `BarWidget.qml`. Set the name, description, category and icon.
3. Replace the data part (`memProc` and the timer) with yours. Keep it gated on
   `root.live`, so it reads only while the section is on screen.
4. Put settings you want kept in `manifest.json`'s `schema`: `boolean`, `enum`,
   `integer` or `string`. *Edit sidebar* › the section › Widget options draws
   them with the sidebar's own `SwitchRow`, `Segmented`, `StepRow` and field.
5. Go through the checklist in [DESIGN.md §7](../DESIGN.md#7-checklist-for-new-ui)
   and look at your controls next to [components.html](../components.html).

## What's in BarWidget.qml

| Part | Why |
| --- | --- |
| Token block (`fg`, `dim`, `faint`, `bg`, `urgent`, `tint(a)`) | The only colours in the file. Everything below uses them, so a theme switch restyles the widget. |
| `sidebarShown`, `sidebarTitled`, `sidebarTitle`, `sidebarNote` | What the sidebar tells the widget and reads back (see DESIGN.md §3). |
| `Caption`, `FigureRow`, `SwitchRow` | Copies of the sidebar's own pieces, sized and coloured the same. Add more the same way rather than styling one-offs. |
| `BarIconButton` + `KeyboardPanel` | How the widget opens from the stock bar; in the sidebar the panel's content is shown as the section. |

It works at the panel's 220 px minimum width.

# Screen time

Today's screen time and the system's uptime at a glance, for Omarchy.

- A ring of 24 segments fills as today's screen time nears your **daily goal**.
  It's full at 100%. Past the goal it stays full and turns the theme's accent
  colour.
- Today's total is shown in the middle as `2h 10m`, or `42m` under an hour.
- How long the system has been up is shown under the ring as `up 3d 4h`, or
  `up 5h 18m` under a day (read from `/proc/uptime`).
- **Hover or click** the ring to see the goal and how much of it you've reached,
  e.g. `2h 10m of 4h · 54%`. A click keeps it shown until you click again.

In jake.sidebar, add it as a section: *Edit sidebar* › + Add section › Screen
time (or search "uptime", "screen time" or "usage"). It fits tightly, without
the popup's padding (`tightInSidebar`). In the stock bar it opens from the icon.

## What counts as screen time

Once a minute, whether or not the section is on screen, `screen-time.sh tick`
adds the time since the last tick to today's total if all of these are true:

- hyprlock isn't running, now or at the last tick. A lock from hypridle counts
  as "away".
- at least one monitor is powered on (DPMS), now and at the last tick
- the last tick was at most 3 minutes ago. A suspend, or time the sidebar wasn't
  running, isn't counted.

Keyboard and mouse idleness isn't tracked beyond that.

## Options

In jake.sidebar: *Edit sidebar* › the section › Widget options. Changes apply
straight away.

| Option | Values |
| --- | --- |
| `goal` | daily goal in hours, 1–16 (default 4) |
| `showUptime` | show the uptime line under the ring (default on) |
| `size` | the ring's diameter in px, 60–200 (default 100). From 140 up, a dim "today" shows under the figure. |

## Where the data is kept

`~/.local/state/jake-screen-time/screen-time.json` (or under `$XDG_STATE_HOME`)
holds the seconds counted for each local date, for the last 31 days, and when
the last tick was. Today's total starts at 0 after local midnight, and is kept
across restarts of the sidebar or quickshell. Writes go to a temporary file that
is then moved into place, under a `flock`, so a crash can't leave the file half
written.

Only today is shown. To look at the rest:

```
jq .days ~/.local/state/jake-screen-time/screen-time.json
```

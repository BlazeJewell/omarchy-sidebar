# Discord

Who's in a Discord server's voice channels, without opening Discord. In
jake.sidebar add it once per server (*Edit sidebar* › + Add section › Discord,
then set the server ID in Widget options).

Each voice channel with someone in it is one block: the channel's name, then
the people in it on one line, joined by "·". Someone muted shows a dim mic
mark after their name; someone deafened shows a headphones mark instead. It
doesn't matter whether they did it themselves or the server did. Empty
channels and people who aren't in voice are hidden. The section's title is the
server's name and the note says how many are in voice (e.g. "3 in voice").
Click a channel to open it in Discord.

## Options

In jake.sidebar: *Edit sidebar* › the section › Widget options. Each section
has its own.

| Option | Values |
| --- | --- |
| `serverId` | the server's ID (a long number) |
| `maxRows` | the most rows shown, 1–20 (default 6). Each channel and each person counts as one row. The rest show as "+N more" |

In the stock bar, or to set it from a terminal when the widget is on the bar:

```
omarchy bar set jake.discord serverId <id>
```

### Finding a server ID

1. In Discord: *User Settings* › *Advanced* › turn on **Developer Mode**.
2. Right-click the server's icon › **Copy Server ID**.

### Turning on the server's widget

The widget reads the server's public widget data, so a server admin (someone
with *Manage Server*) has to turn it on once: *Server Settings* › *Widget* ›
**Enable Server Widget**. Until then the section says "Server widget is off ·
see README".

## Messages

| Message | Means |
| --- | --- |
| Set a server ID in Widget options | `serverId` is empty |
| Server widget is off · see README | the server's widget is turned off (see above) |
| Server not found | the ID is wrong |
| Can't reach Discord | no answer and nothing saved yet; it tries again every 30 s |
| Nobody in voice | the server's voice channels are all empty |
| Offline · N min ago (the note) | no answer: the last result stays shown |

## Limits

It only uses the server's public widget data, with no login, bot token or
Discord's local RPC. So:

- Voice channels that `@everyone` can't see aren't shown, and neither are
  servers whose widget is off.
- Discord's widget data lists about 100 members, so on a big server some
  people in voice may be missing.
- There's no speaking, streaming, video or activity indicator, and no avatars.
- Clicking only opens the channel in Discord. It can't join, mute or do
  anything else.
- No text channels, messages, unread counts or DMs.

## How it works

- `discord.sh` fetches `https://discord.com/api/guilds/<serverId>/widget.json`
  with `curl` and `jq`.
- Data is fetched **only while the section is on screen** (not folded, sidebar
  not tucked away), every 30 s. Each server's last result is cached in
  `~/.cache/jake-discord/<serverId>.json`, so it shows straight away after a
  restart.
- Clicking a channel runs `xdg-open discord://-/channels/<serverId>/<channelId>`.

In jake.sidebar it fits tightly, without the popup's padding (`tightInSidebar`).
With the section's Title on, the title is the server's name and the note sits on
its right; with it off, the note sits above the list.

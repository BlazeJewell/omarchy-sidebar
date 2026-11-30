# Steam

Steam at a glance for Omarchy, without opening the Steam client. One widget
with four views; in jake.sidebar add it once per view (*Edit sidebar* › + Add
section › Steam, then pick the view in Widget options).

| View | Shows | Click a row |
| --- | --- | --- |
| `friends` | Friends who are online: in a game first (with the game), then online and away. Offline friends are hidden; the note says how many are online. | Their profile in Steam |
| `wishlist` | Wishlist games on sale now, biggest discount first, with the discount and the sale price in your store's currency. | The game's store page |
| `recent` | Games played in the last 2 weeks, most recent first, with hours played in those 2 weeks. | Launches the game |
| `playtime` | Today's and the last 7 days' play time (h:mm), and a bar per day. | — |

## Options

In jake.sidebar: *Edit sidebar* › the section › Widget options.

| Option | Values |
| --- | --- |
| `view` | `friends` · `wishlist` · `recent` · `playtime` (each section has its own) |
| `maxRows` | the most rows a list shows, 1–20 (default 6); the rest show as "+N more" |
| `apiKey` | your Steam Web API key |
| `steamId` | your SteamID64 |

The **API key and SteamID64 are shared by every Steam section**, so they're
entered once (under *All Steam sections* in Widget options; saved in
`~/.config/omarchy/sidebar-settings.json` as `sharedOpts`). In the stock bar,
or to set them from a terminal when the widget is on the bar:

```
omarchy bar set jake.steam apiKey <key>
omarchy bar set jake.steam steamId 7656119xxxxxxxxxx
```

### Getting an API key

1. Sign in at <https://steamcommunity.com/dev/apikey>.
2. Enter any domain name (e.g. `localhost`), agree, and register.
3. Copy the key shown there.

Keep it to yourself: it's tied to your account. The widget passes it to its
script in the environment, never on a command line.

### Finding your SteamID64

It's the 17-digit number starting `7656119`:

- In Steam: your name (top right) › *Account details*: it's under your account name.
- Or open your profile in a browser: a profile without a custom URL shows it
  as `steamcommunity.com/profiles/7656119…`. With a custom URL, paste it into a
  lookup site such as steamid.io.

## Privacy settings each view needs

Steam profile › *Edit profile* › *Privacy settings*:

| View | Needs |
| --- | --- |
| `friends` | **Friends list: Public** (otherwise "Friends list is private"). Friends' games show only if *their* game details are visible to you. |
| `wishlist` | **Game details: Public** (the wishlist follows it) |
| `recent` | **Game details: Public** (otherwise "Game details are private · set them to Public") |
| `playtime` | Nothing: it's counted on this machine and needs no key |

## How it works

- `steam.sh` does the fetching with `curl` and `jq` from the Steam Web API
  (`GetFriendList` + `GetPlayerSummaries`, `GetOwnedGames`, `GetWishlist` +
  `IStoreBrowseService/GetItems`). Prices use your profile's country, else your
  locale's, else US.
- Data is fetched **only while the section is on screen** (not folded, sidebar
  not tucked away): friends every 60 s, recent every 10 min, wishlist every
  hour. In between, and when Steam can't be reached, the last result stays
  shown (the note then says "Offline · N min ago"). Results are cached in
  `~/.cache/jake-steam/`, so they show straight away after a restart.
- **Playtime** counts time while a Steam game is running on this machine (Steam
  starts every game under its `reaper SteamLaunch AppId=…` process), checked
  once a minute while a playtime section exists, hidden or not. Daily totals
  are kept in `~/.local/state/jake-steam/playtime.json` (the last 31 days), so
  they survive restarts. Time when the shell wasn't running isn't counted, and
  neither are other launchers (Heroic, Lutris) or other machines.

In jake.sidebar it fits tightly, without the popup's padding (`tightInSidebar`).
With the section's Title on, the title names the view (FRIENDS, ON SALE,
RECENT, PLAYTIME) and the note (e.g. "5 online") sits on its right; with it off,
the note sits above the list.

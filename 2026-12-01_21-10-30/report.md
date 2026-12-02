# Bug report · 2026-12-01 21:10:30

Unable to return to workspace 1, due to there being no windows openned in that workspace.

## Versions
- sidebar: bf9551c
- omarchy: 4.5.0-3
- mode: sidebar + desktop

## Sidebar state
- monitor: eDP-1
- quick settings: closed
- search: closed
- overview: closed
- edit sidebar: closed
- calendar: closed
- expanded apps: firefox, lanes
- sections: clock, search, apps, w:codesdilkhush.sysmon, w:zoltanf.agents, bottom
- pinned: firefox, lanes
- minimized: foot, org.omarchy.agent, chrome-discord.com__channels_@me-Default, firefox

## Timeline
- events.jsonl: 81 events from the last 2 minutes
- sidebar.log: 0 warnings / errors

## Monitors  (hyprctl monitors -j)
```json
[{
    "id": 0,
    "name": "eDP-1",
    "description": "Panasonic Industry Company TDM13O56     0x05A11100",
    "make": "Panasonic Industry Company",
    "model": "TDM13O56    ",
    "serial": "0x05A11100",
    "width": 3000,
    "height": 2000,
    "physicalWidth": 290,
    "physicalHeight": 190,
    "refreshRate": 59.98500,
    "x": 0,
    "y": 0,
    "activeWorkspace": {
        "id": 2,
        "name": "2"
    },
    "specialWorkspace": {
        "id": 0,
        "name": ""
    },
    "reserved": [280, 0, 0, 0],
    "scale": 1.6,
    "transform": 0,
    "focused": true,
    "dpmsStatus": true,
    "vrr": false,
    "solitary": "0",
    "solitaryBlockedBy": ["WINDOWED","CANDIDATE"],
    "activelyTearing": false,
    "tearingBlockedBy": ["NOT_TORN","USER","CANDIDATE","HW_CURSOR"],
    "directScanoutTo": "0",
    "directScanoutBlockedBy": ["USER","CANDIDATE"],
    "disabled": false,
    "currentFormat": "XRGB8888",
    "mirrorOf": "none",
    "availableModes": ["3000x2000@59.98Hz"],
    "colorManagementPreset": "srgb",
    "sdrBrightness": 1,
    "sdrSaturation": 1,
    "sdrMinLuminance": 0.2,
    "sdrMaxLuminance": 80,
    "hardwareCursorsInUse": true
}]
```

## Windows  (hyprctl clients -j)
```json
[{
    "address": "0x555dbbfc7830",
    "mapped": true,
    "hidden": false,
    "visible": true,
    "acceptsInput": true,
    "at": [-1431, 12],
    "size": [1571, 1226],
    "workspace": {
        "id": -98,
        "name": "special:minimized"
    },
    "floating": true,
    "monitor": 0,
    "class": "foot",
    "title": "jake@SurfaceBook2:~/.local/share/lanes/worktrees/omarchy-sidebar/OS-5",
    "initialClass": "foot",
    "initialTitle": "foot",
    "pid": 1318163,
    "xwayland": false,
    "pinned": false,
    "pinFullscreened": false,
    "fullscreen": 0,
    "fullscreenClient": 0,
    "fullscreenHandler": "default",
    "allowedOverFullscreen": true,
    "grouped": [],
    "tags": ["omarchy-minimized-from-2", "terminal*", "transparent-window*"],
    "swallowing": "0x0",
    "focusHistoryID": 4,
    "inhibitingIdle": false,
    "xdgTag": "",
    "xdgDescription": "",
    "contentType": "none",
    "tearingHint": false,
    "stableId": "18000014"
},{
    "address": "0x555dbd6cd630",
    "mapped": true,
    "hidden": false,
    "visible": true,
    "acceptsInput": true,
    "at": [-1431, 12],
    "size": [1571, 1226],
    "workspace": {
        "id": -98,
        "name": "special:minimized"
    },
    "floating": true,
    "monitor": 0,
    "class": "org.omarchy.agent",
    "title": "◐ BlazeJewell/lanes installation",
    "initialClass": "org.omarchy.agent",
    "initialTitle": "foot",
    "pid": 3770607,
    "xwayland": false,
    "pinned": false,
    "pinFullscreened": false,
    "fullscreen": 0,
    "fullscreenClient": 0,
    "fullscreenHandler": "default",
    "allowedOverFullscreen": true,
    "grouped": [],
    "tags": ["omarchy-minimized-from-2", "omarchy-mode-opened*", "terminal*", "transparent-window*"],
    "swallowing": "0x0",
    "focusHistoryID": 3,
    "inhibitingIdle": false,
    "xdgTag": "",
    "xdgDescription": "",
    "contentType": "none",
    "tearingHint": false,
    "stableId": "18000008"
},{
    "address": "0x555dbd6bbe70",
    "mapped": true,
    "hidden": false,
    "visible": true,
    "acceptsInput": true,
    "at": [-1431, 12],
    "size": [1571, 1226],
    "workspace": {
        "id": -98,
        "name": "special:minimized"
    },
    "floating": true,
    "monitor": 0,
    "class": "chrome-discord.com__channels_@me-Default",
    "title": "• Discord | #general | gaming",
    "initialClass": "chrome-discord.com__channels_@me-Default",
    "initialTitle": "discord.com_/channels/@me",
    "pid": 4110178,
    "xwayland": false,
    "pinned": false,
    "pinFullscreened": false,
    "fullscreen": 0,
    "fullscreenClient": 0,
    "fullscreenHandler": "default",
    "allowedOverFullscreen": true,
    "grouped": [],
    "tags": ["omarchy-minimized-from-2"],
    "swallowing": "0x0",
    "focusHistoryID": 2,
    "inhibitingIdle": false,
    "xdgTag": "",
    "xdgDescription": "",
    "contentType": "none",
    "tearingHint": false,
    "stableId": "18000011"
},{
    "address": "0x555dbbe072f0",
    "mapped": true,
    "hidden": false,
    "visible": true,
    "acceptsInput": true,
    "at": [-1431, 12],
    "size": [1571, 1226],
    "workspace": {
        "id": -98,
        "name": "special:minimized"
    },
    "floating": true,
    "monitor": 0,
    "class": "firefox",
    "title": "Linus Torvalds’ Debug Session From Hell and AI Tried to Give Up - YouTube — Mozilla Firefox",
    "initialClass": "firefox",
    "initialTitle": "Mozilla Firefox",
    "pid": 3765134,
    "xwayland": false,
    "pinned": false,
    "pinFullscreened": false,
    "fullscreen": 0,
    "fullscreenClient": 0,
    "fullscreenHandler": "default",
    "allowedOverFullscreen": true,
    "grouped": [],
    "tags": ["firefox-based-browser*", "omarchy-minimized-from-2"],
    "swallowing": "0x0",
    "focusHistoryID": 1,
    "inhibitingIdle": false,
    "xdgTag": "",
    "xdgDescription": "",
    "contentType": "none",
    "tearingHint": false,
    "stableId": "18000005"
},{
    "address": "0x555dbc0757c0",
    "mapped": true,
    "hidden": false,
    "visible": true,
    "acceptsInput": true,
    "at": [292, 12],
    "size": [1571, 1226],
    "workspace": {
        "id": 2,
        "name": "2"
    },
    "floating": false,
    "monitor": 0,
    "class": "lanes",
    "title": "Lanes",
    "initialClass": "lanes",
    "initialTitle": "Lanes",
    "pid": 1424843,
    "xwayland": false,
    "pinned": false,
    "pinFullscreened": false,
    "fullscreen": 0,
    "fullscreenClient": 0,
    "fullscreenHandler": "default",
    "allowedOverFullscreen": true,
    "grouped": [],
    "tags": [],
    "swallowing": "0x0",
    "focusHistoryID": 0,
    "inhibitingIdle": false,
    "xdgTag": "",
    "xdgDescription": "",
    "contentType": "none",
    "tearingHint": false,
    "stableId": "18000019"
}]
```

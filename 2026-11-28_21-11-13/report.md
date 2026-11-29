# Bug report · 2026-11-28 21:11:13

_(no description)_

## Versions
- sidebar: d818b5c
- omarchy: 4.5.0-3
- mode: sidebar + desktop

## Sidebar state
- monitor: DP-2
- quick settings: closed
- search: open (root)
- overview: closed
- edit sidebar: closed
- calendar: closed
- expanded apps: none
- sections: clock, system, w:jake.audio-meter, search, apps, w:akitaonrails.ai-usagebar, w:jake.keyboard-light, bottom
- pinned: Discord, steam, firefox, lanes
- minimized: chrome-discord.com__channels_@me-Default, steam, steam, foot

## Timeline
- events.jsonl: 11 events from the last 2 minutes
- sidebar.log: 20 warnings / errors

## Monitors  (hyprctl monitors -j)
```json
[{
    "id": 1,
    "name": "DP-2",
    "description": "Microstep MPG 274U E16M CF0H235800034",
    "make": "Microstep",
    "model": "MPG 274U E16M",
    "serial": "CF0H235800034",
    "width": 3840,
    "height": 2160,
    "physicalWidth": 600,
    "physicalHeight": 340,
    "refreshRate": 160.00000,
    "x": 0,
    "y": 0,
    "activeWorkspace": {
        "id": 1,
        "name": "1"
    },
    "specialWorkspace": {
        "id": 0,
        "name": ""
    },
    "reserved": [360, 0, 0, 0],
    "scale": 1.25,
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
    "availableModes": ["3840x2160@160.00Hz","3840x2160@60.00Hz","3840x2160@144.00Hz","3840x2160@120.00Hz","3840x2160@119.88Hz","3840x2160@120.00Hz","3840x2160@60.00Hz","3840x2160@59.94Hz","2560x1440@120.00Hz","2560x1440@75.00Hz","2560x1440@60.00Hz","1920x1080@144.00Hz","1920x1080@120.00Hz","1920x1080@119.88Hz","1920x1080@60.00Hz","1920x1080@60.00Hz","1920x1080@59.94Hz","1920x1080@50.00Hz","1680x1050@59.95Hz","1280x1024@75.03Hz","1280x1024@60.02Hz","1440x900@59.89Hz","1280x720@120.00Hz","1280x720@119.88Hz","1280x720@60.00Hz","1280x720@59.94Hz","1280x720@50.00Hz","1024x768@75.03Hz","1024x768@60.00Hz","800x600@75.00Hz","800x600@60.32Hz","720x576@50.00Hz","720x480@60.00Hz","720x480@59.94Hz","640x480@75.00Hz","640x480@60.00Hz","640x480@59.94Hz","640x480@59.94Hz","720x400@70.08Hz"],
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
    "address": "0x561930161860",
    "mapped": true,
    "hidden": false,
    "visible": true,
    "acceptsInput": true,
    "at": [190, 10],
    "size": [2692, 1708],
    "workspace": {
        "id": -98,
        "name": "special:minimized"
    },
    "floating": true,
    "monitor": 1,
    "class": "chrome-discord.com__channels_@me-Default",
    "title": "• Discord | #general | GOYIM strike 2",
    "initialClass": "chrome-discord.com__channels_@me-Default",
    "initialTitle": "discord.com_/channels/@me",
    "pid": 507266,
    "xwayland": false,
    "pinned": false,
    "pinFullscreened": false,
    "fullscreen": 0,
    "fullscreenClient": 0,
    "fullscreenHandler": "default",
    "allowedOverFullscreen": true,
    "grouped": [],
    "tags": ["omarchy-minimized-from-1"],
    "swallowing": "0x0",
    "focusHistoryID": 4,
    "inhibitingIdle": false,
    "xdgTag": "",
    "xdgDescription": "",
    "contentType": "none",
    "tearingHint": false,
    "stableId": "180000ab"
},{
    "address": "0x56192fdb5b50",
    "mapped": true,
    "hidden": false,
    "visible": true,
    "acceptsInput": true,
    "at": [866, 10],
    "size": [1341, 1708],
    "workspace": {
        "id": -98,
        "name": "special:minimized"
    },
    "floating": true,
    "monitor": 1,
    "class": "steam",
    "title": "Steam",
    "initialClass": "steam",
    "initialTitle": "Steam",
    "pid": 4778,
    "xwayland": true,
    "pinned": false,
    "pinFullscreened": false,
    "fullscreen": 0,
    "fullscreenClient": 0,
    "fullscreenHandler": "default",
    "allowedOverFullscreen": true,
    "grouped": [],
    "tags": ["omarchy-minimized-from-1"],
    "swallowing": "0x0",
    "focusHistoryID": 5,
    "inhibitingIdle": false,
    "xdgTag": "",
    "xdgDescription": "",
    "contentType": "none",
    "tearingHint": false,
    "stableId": "18000040"
},{
    "address": "0x56193024bd80",
    "mapped": true,
    "hidden": false,
    "visible": true,
    "acceptsInput": true,
    "at": [866, 10],
    "size": [1341, 1708],
    "workspace": {
        "id": -98,
        "name": "special:minimized"
    },
    "floating": true,
    "monitor": 1,
    "class": "steam",
    "title": "Friends List",
    "initialClass": "steam",
    "initialTitle": "Friends List",
    "pid": 4778,
    "xwayland": true,
    "pinned": false,
    "pinFullscreened": false,
    "fullscreen": 0,
    "fullscreenClient": 0,
    "fullscreenHandler": "default",
    "allowedOverFullscreen": true,
    "grouped": [],
    "tags": ["omarchy-minimized-from-1"],
    "swallowing": "0x0",
    "focusHistoryID": 3,
    "inhibitingIdle": false,
    "xdgTag": "",
    "xdgDescription": "",
    "contentType": "none",
    "tearingHint": false,
    "stableId": "180001db"
},{
    "address": "0x56193013f500",
    "mapped": true,
    "hidden": false,
    "visible": true,
    "acceptsInput": true,
    "at": [190, 63],
    "size": [2785, 1655],
    "workspace": {
        "id": -98,
        "name": "special:minimized"
    },
    "floating": true,
    "monitor": 1,
    "class": "foot",
    "title": "jake@omarchyPC:~/.local/share/lanes/worktrees/omarchy-sidebar/OS-1",
    "initialClass": "foot",
    "initialTitle": "foot",
    "pid": 1440490,
    "xwayland": false,
    "pinned": false,
    "pinFullscreened": false,
    "fullscreen": 0,
    "fullscreenClient": 0,
    "fullscreenHandler": "default",
    "allowedOverFullscreen": true,
    "grouped": [],
    "tags": ["omarchy-minimized-from-1", "terminal*", "transparent-window*"],
    "swallowing": "0x0",
    "focusHistoryID": 2,
    "inhibitingIdle": false,
    "xdgTag": "",
    "xdgDescription": "",
    "contentType": "none",
    "tearingHint": false,
    "stableId": "18000266"
},{
    "address": "0x5619301c5240",
    "mapped": true,
    "hidden": false,
    "visible": true,
    "acceptsInput": true,
    "at": [2467, 10],
    "size": [595, 1708],
    "workspace": {
        "id": 1,
        "name": "1"
    },
    "floating": false,
    "monitor": 1,
    "class": "firefox",
    "title": "LA-4 · Mockups shown inside Lanes — Mozilla Firefox",
    "initialClass": "firefox",
    "initialTitle": "Mozilla Firefox",
    "pid": 1492650,
    "xwayland": false,
    "pinned": false,
    "pinFullscreened": false,
    "fullscreen": 0,
    "fullscreenClient": 0,
    "fullscreenHandler": "default",
    "allowedOverFullscreen": true,
    "grouped": [],
    "tags": ["firefox-based-browser*"],
    "swallowing": "0x0",
    "focusHistoryID": 1,
    "inhibitingIdle": false,
    "xdgTag": "",
    "xdgDescription": "",
    "contentType": "none",
    "tearingHint": false,
    "stableId": "1800026a"
},{
    "address": "0x56192fccdb50",
    "mapped": true,
    "hidden": false,
    "visible": true,
    "acceptsInput": true,
    "at": [370, 10],
    "size": [2087, 1708],
    "workspace": {
        "id": 1,
        "name": "1"
    },
    "floating": false,
    "monitor": 1,
    "class": "lanes",
    "title": "OS-2 — Lanes",
    "initialClass": "lanes",
    "initialTitle": "Lanes",
    "pid": 1373373,
    "xwayland": false,
    "pinned": false,
    "pinFullscreened": false,
    "fullscreen": 0,
    "fullscreenClient": 0,
    "fullscreenHandler": "default",
    "allowedOverFullscreen": true,
    "grouped": [],
    "tags": ["omarchy-mode-opened*"],
    "swallowing": "0x0",
    "focusHistoryID": 0,
    "inhibitingIdle": false,
    "xdgTag": "",
    "xdgDescription": "",
    "contentType": "none",
    "tearingHint": false,
    "stableId": "18000247"
}]
```

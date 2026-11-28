-- Dialogs open from the sidebar, for the jake.sidebar plugin.
--
-- Omarchy floats the desktop portal's windows (file open / save, screen share,
-- permission prompts) in the middle of the screen. Here they open against the
-- sidebar instead: right beside it, the full height of the screen, as if the
-- sidebar grew a page. The sidebar sits on the layer above windows, so they
-- start at its edge (the space it reserves) rather than over it. Placed as the
-- window opens: Omarchy's floating-window tag sizes and centres it after any
-- static rule, so a rule alone doesn't stick.

local GAP = 10
local WIDTH = 760

local TITLES = {
  "^Open.*Files?", "^Open [Ff]older", "^Save.*Files?", "^Save.*As", "^Save$", "^All Files",
  "wants to open", "wants to save", "^[Cc]hoose",
}
local DIALOG_APPS = { sublime_text = true, DesktopEditors = true, ["org.gnome.Nautilus"] = true }

local function is_dialog(window)
  local class = window.class or ""
  if class == "xdg-desktop-portal-gtk" or class == "hyprland-share-picker" then return true end
  if not DIALOG_APPS[class] then return false end
  local title = window.title or ""
  for _, pattern in ipairs(TITLES) do
    if title:find(pattern) then return true end
  end
  return false
end

local function xy(v)
  if type(v) ~= "table" then return nil end
  return v.x or v[1], v.y or v[2]
end

hl.on("window.open", function(window)
  if not window or not is_dialog(window) then return end
  local mon = window.monitor
  if not mon then return end
  local mx, my = mon.x, mon.y
  if not mx then mx, my = xy(mon.position) end
  mx, my = mx or 0, my or 0
  local scale = tonumber(mon.scale) or 1
  local mh = math.floor((tonumber(mon.height) or 1080) / scale)
  local reserved = type(mon.reserved) == "table" and mon.reserved or {}
  local left = reserved.left or reserved[1] or 0
  local top = reserved.top or reserved[2] or 0
  local bottom = reserved.bottom or reserved[4] or 0
  local w = "address:" .. window.address
  hl.dispatch(hl.dsp.window.float({ action = "on", window = w }))
  hl.dispatch(hl.dsp.window.resize({ x = WIDTH, y = mh - top - bottom - GAP * 2, window = w }))
  hl.dispatch(hl.dsp.window.move({ x = mx + left + GAP, y = my + top + GAP, window = w }))
end)

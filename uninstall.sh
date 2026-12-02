#!/bin/bash
# Undo install.sh: back to Omarchy's bar and dock, Hyprland side unloaded.
#   ./uninstall.sh            keep the plugin folder and your layout files
#   ./uninstall.sh --purge    also delete them
set -uo pipefail
DEST="$HOME/.config/omarchy/plugins/jake.sidebar"
omarchy bar reset
omarchy plugin enable omarchy.dock >/dev/null 2>&1 || true
omarchy plugin disable jake.notifications >/dev/null 2>&1 || true
omarchy plugin enable omarchy.notifications >/dev/null 2>&1 || true
rm -f "$HOME/.config/omarchy/plugins/jake.notifications"
for name in polkit clipboard emojis image-picker reminders osd; do
  omarchy plugin disable "jake.$name" >/dev/null 2>&1 || true
  omarchy plugin enable "omarchy.$name" >/dev/null 2>&1 || true
  rm -f "$HOME/.config/omarchy/plugins/jake.$name"
done
for name in audio-meter steam screen-time discord; do
  omarchy plugin disable "jake.$name" >/dev/null 2>&1 || true
  [[ -L $HOME/.config/omarchy/plugins/jake.$name ]] && rm -f "$HOME/.config/omarchy/plugins/jake.$name"
done
rm -f "$DEST/.setup-done" "$DEST/.setup-popups"   # so using the sidebar again sets it up again
bash "$DEST/hypr-link.sh" --remove
if [[ ${1:-} == --purge ]]; then
  rm -f "$HOME"/.config/omarchy/sidebar-*.json
  rm -rf "$DEST"
fi
omarchy restart shell >/dev/null 2>&1 || true
echo "Sidebar removed.${1:+ (purged)}"

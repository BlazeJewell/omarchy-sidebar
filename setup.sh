#!/bin/bash
# Run by the sidebar every time it starts (and by install.sh), so that
# `omarchy plugin add` gives the whole rice without running anything else.
#
# Every start: hook up the Hyprland side if it isn't (hypr-link.sh; cheap
# when it's already there), and link in the section widgets (audio-meter/,
# steam/, screen-time/, discord/) if they aren't.
#
# Once per install: turn off Omarchy's dock (the sidebar lists apps itself)
# and dock notifications top-left against the sidebar (notifications/, linked
# in as its own plugin, jake.notifications). "Once" is remembered by
# .setup-done in this folder: it survives `omarchy plugin update`, so turning
# the dock back on afterwards sticks, and goes away with the folder, so
# removing and re-adding the plugin sets it up again.
#
# Once per pop-up: Omarchy's pop-ups drawn at the bottom of the sidebar
# instead (polkit/, clipboard/, emojis/, image-picker/, reminders/, osd/).
# Checked every start, so one an update adds is set up on machines that were
# set up before it existed; each is remembered in .setup-popups, so putting
# one back to Omarchy's afterwards sticks.
#   setup.sh           as above
#   setup.sh --force   redo the once-per-install part (install.sh)
set -u
here=$(cd "$(dirname "$0")" && pwd)
done_file="$here/.setup-done"

bash "$here/hypr-link.sh"

# Every start too: the section widgets (audio-meter/, steam/, screen-time/,
# discord/) are linked in so they can be added as sections (they aren't turned
# on); a new one shows up without redoing the once-per-install part.
for name in audio-meter steam screen-time discord; do
  link="$HOME/.config/omarchy/plugins/jake.$name"
  [[ $(readlink "$link" 2>/dev/null) == "$here/$name" ]] && continue
  if [[ -L $link || ! -e $link ]]; then
    ln -sfn "$here/$name" "$link"
    omarchy-shell shell rescanPlugins >/dev/null 2>&1 || true
  fi
done

# one at a time: the sidebar may start again while this runs (enabling a
# plugin can restart the shell)
exec 9>"${XDG_RUNTIME_DIR:-/tmp}/jake-sidebar-setup.lock"
flock 9
popups_file="$here/.setup-popups"
if [[ ${1:-} == --force ]]; then
  rm -f "$done_file" "$popups_file"
  force=1
else
  force=0
fi

if [[ ! -e $done_file ]]; then
  date -Is > "$done_file"

  omarchy plugin disable omarchy.dock >/dev/null 2>&1 || true

  link="$HOME/.config/omarchy/plugins/jake.notifications"
  if [[ -L $link || ! -e $link ]]; then
    ln -sfn "$here/notifications" "$link"
    omarchy-shell shell rescanPlugins >/dev/null 2>&1 || true
    for _ in $(seq 40); do
      omarchy-plugin-list --json 2>/dev/null | jq -e 'any(.[]; .id == "jake.notifications")' >/dev/null && break
      sleep 0.05
    done
    omarchy plugin enable jake.notifications >/dev/null 2>&1 || true
  fi
fi

# Omarchy's pop-ups are drawn at the bottom of the sidebar too: each folder is
# a clone of the Omarchy plugin, linked in as jake.<name>. The original goes off
# first (only one polkit agent can be registered, and the osd IPC is shared).
# A pop-up already linked in, from before .setup-popups existed, is only
# remembered: it was set up then, and may have been put back since.
for name in polkit clipboard emojis image-picker reminders osd; do
  grep -qx "$name" "$popups_file" 2>/dev/null && continue
  link="$HOME/.config/omarchy/plugins/jake.$name"
  if (( ! force )) && [[ -L $link ]]; then
    echo "$name" >> "$popups_file"
    continue
  fi
  [[ -L $link || ! -e $link ]] || continue
  ln -sfn "$here/$name" "$link"
  omarchy-shell shell rescanPlugins >/dev/null 2>&1 || true
  for _ in $(seq 40); do
    omarchy-plugin-list --json 2>/dev/null | jq -e --arg id "jake.$name" 'any(.[]; .id == $id)' >/dev/null && break
    sleep 0.05
  done
  omarchy plugin disable "omarchy.$name" >/dev/null 2>&1 || true
  omarchy plugin enable "jake.$name" >/dev/null 2>&1 || true
  echo "$name" >> "$popups_file"
done

#!/bin/bash
# Data for the screen time widget (BarWidget.qml). Each command prints one line of JSON:
#   {"ok":true, "today":<secs>, "date":"YYYY-MM-DD", "active":<bool>, "uptime":<secs>}
#
#   screen-time.sh tick   count screen time: adds the time since the last tick to
#                         today if you're at the machine now and were at the last
#                         tick, then prints the totals
#   screen-time.sh read   the totals, without counting anything
#
# "At the machine": hyprlock isn't running and at least one monitor is powered on
# (DPMS). A gap of more than 3 minutes since the last tick (a suspend, or the
# sidebar not running) isn't counted.
#
# Kept in ~/.local/state/jake-screen-time/screen-time.json: seconds per local
# date, the last 31 days.
set -uo pipefail

STATE="${XDG_STATE_HOME:-$HOME/.local/state}/jake-screen-time"
FILE="$STATE/screen-time.json"

uptime_secs() { local u; read -r u _ < /proc/uptime 2>/dev/null; echo "${u%%.*}"; }

active() {
  pgrep -x hyprlock >/dev/null 2>&1 && return 1
  hyprctl monitors -j 2>/dev/null | jq -e 'any(.[]; .dpmsStatus == true)' >/dev/null 2>&1
}

load() { [[ -f $FILE ]] && jq -c . "$FILE" 2>/dev/null || echo '{}'; }

show() {  # show <state json>
  jq -c --arg today "$(date +%F)" --argjson up "$(uptime_secs)" \
    '{ok: true, date: $today, today: ((.days // {})[$today] // 0), active: (.active // false), uptime: $up}' <<<"$1"
}

tick() {
  mkdir -p "$STATE"
  exec 9>"$FILE.lock"; flock -w 5 9 || true
  local now; now=$(date +%s)
  local on=false; active && on=true
  local st; st=$(load)
  # the time since the last tick counts if you were here then and still are
  st=$(jq -c --argjson now "$now" --argjson on "$on" --arg today "$(date +%F)" '
    (.last // 0) as $last
    | (if $on and (.active // false) and ($now - $last) > 0 and ($now - $last) <= 180
       then $now - $last else 0 end) as $add
    | .days = ((.days // {}) | .[$today] = ((.[$today] // 0) + $add) | to_entries | sort_by(.key) | .[-31:] | from_entries)
    | .last = $now | .active = $on' <<<"$st")
  printf '%s\n' "$st" > "$FILE.tmp" && mv "$FILE.tmp" "$FILE"
  show "$st"
}

case "${1:-}" in
  tick) tick ;;
  read) show "$(load)" ;;
  *) echo "usage: screen-time.sh tick|read" >&2; exit 2 ;;
esac

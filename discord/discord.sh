#!/bin/bash
# Data for the Discord widget (BarWidget.qml). Each command prints one line of JSON:
#   {"ok":true, ...}                          the data
#   {"ok":false,"error":"<what to fix>"}      a setting or server problem, said in words
#   {"ok":false,"offline":true}               Discord couldn't be reached; keep what's shown
#
#   discord.sh fetch <serverId>    the server's public widget data (no token or login needed)
#   discord.sh cached <serverId>   the last good result for that server, if any
#
# The result: the server's name, how many are in voice, and the voice channels that
# have someone in them, in the server's order, each with its members:
#   {"ok":true, "at":<unix>, "name":"…", "inVoice":3,
#    "channels":[{"id":"…","name":"General","members":[{"name":"mira","mark":""|"muted"|"deafened"}]}]}
#
# Results are cached in ~/.cache/jake-discord, one file per server.
set -uo pipefail

CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/jake-discord"
ID="${2:-}"

out() { jq -cn "$@"; exit 0; }
fail() { out --arg e "$1" '{ok:false, error:$e}'; }
offline() { out '{ok:false, offline:true}'; }

need_id() {
  [[ -n $ID ]] || fail "Set a server ID in Widget options"
  [[ $ID =~ ^[0-9]{5,25}$ ]] || fail "Server not found"
}

fetch() {
  need_id
  TMP=$(mktemp); trap 'rm -f "$TMP"' EXIT
  local http
  http=$(curl -sS -m 20 -o "$TMP" -w '%{http_code}' "https://discord.com/api/guilds/$ID/widget.json" 2>/dev/null) || http=000
  local body; body=$(cat "$TMP")
  local code; code=$(jq -r '.code // empty' <<<"$body" 2>/dev/null)
  [[ $http == 403 || $code == 50004 ]] && fail "Server widget is off · see README"
  [[ $http == 404 || $http == 400 ]] && fail "Server not found"
  [[ $http == 200 ]] || offline
  # members carry the channel they're in; channels come in the server's order.
  # Deafened wins over muted (one marker each), whoever did it.
  local j
  j=$(jq -c --argjson at "$(date +%s)" '
    (.members // []) as $m
    | { ok: true, at: $at, name: (.name // "Discord"),
        inVoice: ([ $m[] | select(.channel_id != null) ] | length),
        channels: [ (.channels // []) | sort_by(.position) | .[]
          | . as $c
          | { id: $c.id, name: ($c.name // "?"),
              members: [ $m[] | select(.channel_id == $c.id)
                | { name: (.username // "?"),
                    mark: (if (.deaf or .self_deaf) then "deafened"
                           elif (.mute or .self_mute or .suppress) then "muted" else "" end) } ] }
          | select(.members | length > 0) ] }' <<<"$body" 2>/dev/null) || offline
  mkdir -p "$CACHE"
  printf '%s\n' "$j" > "$CACHE/$ID.json.tmp" && mv "$CACHE/$ID.json.tmp" "$CACHE/$ID.json"
  printf '%s\n' "$j"
}

cached() {
  local f="$CACHE/$ID.json"
  [[ -n $ID && -f $f ]] && { cat "$f"; exit 0; }
  out '{ok:false, none:true}'
}

case "${1:-}" in
  fetch) fetch ;;
  cached) cached ;;
  *) echo "usage: discord.sh fetch|cached <serverId>" >&2; exit 2 ;;
esac

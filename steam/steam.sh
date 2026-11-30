#!/bin/bash
# Data for the Steam widget (BarWidget.qml). Each command prints one line of JSON:
#   {"ok":true, ...}                          the data
#   {"ok":false,"error":"<what to fix>"}      a setting or privacy problem, said in words
#   {"ok":false,"offline":true}               Steam couldn't be reached; keep what's shown
#
#   steam.sh friends | recent | wishlist   fetch from the Steam Web API (needs STEAM_KEY and STEAM_ID
#                                          in the environment, so the key isn't on a command line)
#   steam.sh cached <view>                 the last good result for a view, if any
#   steam.sh tick                          count playtime: adds the time since the last tick to
#                                          today if a Steam game is running, then prints the totals
#
# Results are cached in ~/.cache/jake-steam; playtime is kept in ~/.local/state/jake-steam.
set -uo pipefail

API="https://api.steampowered.com"
CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/jake-steam"
STATE="${XDG_STATE_HOME:-$HOME/.local/state}/jake-steam"
KEY="${STEAM_KEY:-}"
ID="${STEAM_ID:-}"

out() { jq -cn "$@"; exit 0; }
fail() { out --arg e "$1" '{ok:false, error:$e}'; }
offline() { out '{ok:false, offline:true}'; }

# GET an API method: the body goes in BODY, the status code in HTTP (000: no answer).
# (Not run in $(…), so both survive the call.)
HTTP=000 BODY=""
TMP=$(mktemp); trap 'rm -f "$TMP"' EXIT
get() {
  local path=$1; shift
  HTTP=$(curl -sS -G -m 20 -o "$TMP" -w '%{http_code}' "$API/$path" "$@" 2>/dev/null) || HTTP=000
  BODY=$(cat "$TMP")
}

need_account() {
  [[ -n $KEY ]] || fail "Add your Steam API key in Widget options"
  [[ -n $ID ]] || fail "Add your SteamID64 in Widget options"
  [[ $ID =~ ^7656119[0-9]{10}$ ]] || fail "SteamID64 should be 17 digits starting 7656119"
}

# a problem every call can have: no answer, or the key refused
check() {
  [[ $HTTP == 000 || $HTTP == 5* ]] && offline
  [[ $HTTP == 403 ]] && fail "Steam refused the API key · check it in Widget options"
  return 0
}

save() {  # save <view> <json>: cache it with the time, and print it
  mkdir -p "$CACHE"
  local j; j=$(jq -c --argjson at "$(date +%s)" '. + {ok:true, at:$at}' <<<"$2") || offline
  printf '%s\n' "$j" > "$CACHE/$1-$ID.json.tmp" && mv "$CACHE/$1-$ID.json.tmp" "$CACHE/$1-$ID.json"
  printf '%s\n' "$j"
  exit 0
}

# GetPlayerSummaries for a comma list of up to 100 ids → {"players":[…]}
summaries() { get ISteamUser/GetPlayerSummaries/v2/ --data-urlencode "key=$KEY" --data-urlencode "steamids=$1"; }  # → BODY

friends() {
  need_account
  get ISteamUser/GetFriendList/v1/ --data-urlencode "key=$KEY" --data-urlencode "steamid=$ID" --data-urlencode "relationship=friend"
  check
  local list=$BODY
  [[ $HTTP == 401 ]] && fail "Friends list is private"
  [[ $HTTP == 200 ]] || offline
  local ids; ids=$(jq -r '.friendslist.friends[]?.steamid' <<<"$list" 2>/dev/null)
  local total; total=$(grep -c . <<<"$ids")
  local players='[]' chunk
  while read -r chunk; do
    [[ -n $chunk ]] || continue
    summaries "$chunk"; check
    [[ $HTTP == 200 ]] || offline
    players=$(jq -c --argjson acc "$players" '$acc + (.response.players // [])' <<<"$BODY") || offline
  done < <(xargs -n 100 <<<"$ids" | tr ' ' ',')
  # online only: in a game first, then online/busy, then away/snooze; by name within each
  save friends "$(jq -c --argjson total "$total" '
    def rank: if (.gameextrainfo // .gameid) then 0 elif (.personastate == 3 or .personastate == 4) then 2 else 1 end;
    def status: if (.gameextrainfo // .gameid) then "ingame"
      elif .personastate == 2 then "busy" elif .personastate == 3 then "away" elif .personastate == 4 then "snooze" else "online" end;
    { total: $total,
      online: [ .[] | select((.personastate // 0) > 0)
                | {id: .steamid, name: (.personaname // "?"), game: (.gameextrainfo // (if .gameid then "In a game" else "" end)),
                   status: status, rank: rank} ]
              | sort_by(.rank, (.name | ascii_downcase)) | map(del(.rank)) }' <<<"$players")"
}

recent() {
  need_account
  get IPlayerService/GetOwnedGames/v1/ --data-urlencode "key=$KEY" --data-urlencode "steamid=$ID" \
    --data-urlencode "include_appinfo=1" --data-urlencode "include_played_free_games=1"
  check
  local r=$BODY
  [[ $HTTP == 401 ]] && fail "Game details are private · set them to Public"
  [[ $HTTP == 200 ]] || offline
  jq -e '.response.games' <<<"$r" >/dev/null 2>&1 || fail "Game details are private · set them to Public"
  # played in the last 2 weeks, most recently played first
  save recent "$(jq -c '{ games: [ .response.games[] | select((.playtime_2weeks // 0) > 0)
      | {appid, name: (.name // ("App " + (.appid|tostring))), mins: .playtime_2weeks, last: (.rtime_last_played // 0)} ]
      | sort_by(-.last) }' <<<"$r")"
}

# the store country for prices: the profile's country, else the locale's, else US
country() {
  summaries "$ID"
  local c; c=$(jq -r '.response.players[0].loccountrycode // empty' <<<"$BODY" 2>/dev/null)
  if [[ -z $c ]]; then c=${LC_ALL:-${LC_MONETARY:-${LANG:-}}}; c=${c%%.*}; c=${c#*_}; fi
  [[ $c =~ ^[A-Z]{2}$ ]] || c=US
  echo "$c"
}

wishlist() {
  need_account
  get IWishlistService/GetWishlist/v1/ --data-urlencode "key=$KEY" --data-urlencode "steamid=$ID"
  check
  local w=$BODY
  [[ $HTTP == 401 ]] && fail "Wishlist is private · set Game details to Public"
  [[ $HTTP == 200 ]] || offline
  jq -e '.response.items' <<<"$w" >/dev/null 2>&1 || fail "Wishlist is empty or private"
  local ids; ids=$(jq -r '.response.items[].appid' <<<"$w")
  local total; total=$(grep -c . <<<"$ids")
  local cc; cc=$(country)   # (its own calls run in a subshell: HTTP and BODY here are untouched)
  local items='[]' chunk
  while read -r chunk; do
    [[ -n $chunk ]] || continue
    local q; q=$(jq -cn --arg cc "$cc" --arg ids "$chunk" \
      '{ids: ($ids | split(" ") | map({appid: tonumber})), context: {language: "english", country_code: $cc}}')
    get IStoreBrowseService/GetItems/v1/ --data-urlencode "input_json=$q"; check
    [[ $HTTP == 200 ]] || offline
    items=$(jq -c --argjson acc "$items" '$acc + (.response.store_items // [])' <<<"$BODY") || offline
  done < <(xargs -n 100 <<<"$ids")
  # on sale now, biggest discount first
  save wishlist "$(jq -c --argjson total "$total" '
    { total: $total,
      sale: [ .[] | select((.best_purchase_option.discount_pct // 0) > 0)
              | {appid, name: (.name // ("App " + (.appid|tostring))), pct: .best_purchase_option.discount_pct,
                 price: (.best_purchase_option.formatted_final_price // "")} ]
            | sort_by(-.pct, .name) }' <<<"$items")"
}

cached() {
  local f="$CACHE/${1:-}-$ID.json"
  [[ -f $f ]] && { cat "$f"; exit 0; }
  out '{ok:false, none:true}'
}

# ---- playtime -----------------------------------------------------------------
# Steam starts every game under its "reaper": reaper SteamLaunch AppId=<id> -- …
running_appid() { pgrep -af 'SteamLaunch AppId=[0-9]+' 2>/dev/null | grep -oP 'AppId=\K[0-9]+' | head -1; }
game_name() {
  local root vdf lib m
  for root in "$HOME/.local/share/Steam" "$HOME/.steam/steam"; do
    vdf="$root/steamapps/libraryfolders.vdf"
    for lib in "$root" $( [[ -f $vdf ]] && grep -oP '"path"\s+"\K[^"]+' "$vdf"); do
      m="$lib/steamapps/appmanifest_$1.acf"
      [[ -f $m ]] && { grep -oP '^\s*"name"\s+"\K[^"]+' "$m" | head -1; return; }
    done
  done
}

tick() {
  mkdir -p "$STATE"
  local f="$STATE/playtime.json"
  exec 9>"$f.lock"; flock -w 5 9 || true
  local now; now=$(date +%s)
  local st='{}'; [[ -f $f ]] && st=$(jq -c . "$f" 2>/dev/null || echo '{}')
  local appid; appid=$(running_appid)
  local game=""
  if [[ -n $appid ]]; then
    game=$(jq -r --arg a "$appid" 'if .appid == $a then .game // "" else "" end' <<<"$st")
    [[ -n $game ]] || game=$(game_name "$appid")
  fi
  # time since the last tick counts if a game was running then and still is
  # (a gap longer than a few minutes means the counter wasn't running: not counted)
  local days=() i
  for i in 6 5 4 3 2 1 0; do days+=("$(date -d "-$i day" +%F),$(date -d "-$i day" +%a)"); done
  st=$(jq -c --argjson now "$now" --arg appid "$appid" --arg game "$game" --arg today "$(date +%F)" '
    (.days // {}) as $d
    | (if $appid != "" and (.appid // "") != "" and ($now - (.last // 0)) <= 180 and ($now - (.last // 0)) > 0
       then $now - .last else 0 end) as $add
    | .days = ($d | .[$today] = ((.[$today] // 0) + $add) | to_entries | sort_by(.key) | .[-31:] | from_entries)
    | .last = $now | .appid = $appid | .game = $game' <<<"$st")
  printf '%s\n' "$st" > "$f.tmp" && mv "$f.tmp" "$f"
  jq -c --arg days "${days[*]}" '
    ($days | split(" ") | map(split(",") | {date: .[0], day: .[1]})) as $week
    | (.days // {}) as $d
    | ($week | map(. + {secs: ($d[.date] // 0)})) as $w
    | {ok: true, today: $w[-1].secs, week: ($w | map(.secs) | add), days: $w, game: .game}' <<<"$st"
}

case "${1:-}" in
  friends) friends ;;
  recent) recent ;;
  wishlist) wishlist ;;
  cached) cached "${2:-}" ;;
  tick) tick ;;
  *) echo "usage: steam.sh friends|recent|wishlist|cached <view>|tick" >&2; exit 2 ;;
esac

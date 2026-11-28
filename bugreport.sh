#!/bin/bash
# Bug reports for the sidebar (Report a bug, in the bottom row / Super+Alt+B).
#
#   bugreport.sh capture <mode> <sidebar-width>
#       Takes the screenshots straight away (before the form shows), plus the
#       monitor and window lists and the shell's warnings from the last 2
#       minutes, into a scratch folder. Prints one line per result:
#         dir <path>
#         shot <output> ok <w> <h> <file>   |   shot <output> fail <reason>
#         warnings <count>
#         problem <text>
#       <mode> is "desktop" (every monitor) or "sidebar" (only the sidebar's strip).
#   bugreport.sh discard <dir>
#   bugreport.sh save <dir> <meta-json> [<event-json>...]
#       Writes events.jsonl and report.md, moves the folder to
#       ~/.local/state/jake.sidebar/bug-reports/<stamp>/, copies the path,
#       posts it to GitHub (if meta.github) and shows a notification.
#   bugreport.sh post <report-dir>
#       (Re)posts a saved report to GitHub as an issue.

set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
SCRATCH="${XDG_RUNTIME_DIR:-/tmp}/jake-sidebar-bug"
REPORTS="${XDG_STATE_HOME:-$HOME/.local/state}/jake.sidebar/bug-reports"
BRANCH="bug-reports"
WINDOW_SECONDS=120

problem() { echo "$1" >> "$DIR/problems.txt"; echo "problem $1"; }

# ---- capture -----------------------------------------------------------------
capture() {
  local mode="${1:-desktop}" sbw="${2:-0}"
  local stamp; stamp="$(date +%Y-%m-%d_%H-%M-%S)"
  DIR="$SCRATCH/$stamp"
  mkdir -p "$DIR" || { echo "problem can't create $DIR"; exit 1; }
  : > "$DIR/problems.txt"
  echo "$mode" > "$DIR/mode"
  echo "dir $DIR"

  local mons; mons="$(hyprctl monitors -j 2>/dev/null)"
  if [ -z "$mons" ] || ! jq -e 'type == "array"' >/dev/null 2>&1 <<<"$mons"; then
    problem "hyprctl monitors failed: no monitor list, so no screenshots"
    mons="[]"
  fi

  # Screenshots first, all at once, so they show the moment the button was pressed.
  if ! command -v grim >/dev/null 2>&1; then
    problem "grim isn't installed, so there are no screenshots"
    jq -r '.[].name' <<<"$mons" | while read -r name; do echo "shot $name fail grim isn't installed"; done
  else
    local pids=() names=() files=()
    while IFS=$'\t' read -r name x y w h scale transform; do
      [ -n "$name" ] || continue
      local file err
      if [ "$mode" = "sidebar" ]; then
        # the sidebar's strip, in layout (logical) coordinates
        local lh; lh="$(awk -v w="$w" -v h="$h" -v s="$scale" -v t="$transform" 'BEGIN { v = (t % 2 == 1 ? w : h) / s; printf "%d", v + 0.5 }')"
        file="$DIR/screen-sidebar-$name.png"
        grim -g "$x,$y ${sbw}x$lh" "$file" 2>"$file.err" &
      else
        file="$DIR/screen-$name.png"
        grim -o "$name" "$file" 2>"$file.err" &
      fi
      pids+=($!); names+=("$name"); files+=("$file")
    done < <(jq -r '.[] | [.name, .x, .y, .width, .height, .scale, .transform] | @tsv' <<<"$mons")
    local i
    for i in "${!pids[@]}"; do
      local name="${names[$i]}" file="${files[$i]}" rc=0
      wait "${pids[$i]}" || rc=$?
      if [ "$rc" -eq 0 ] && [ -s "$file" ]; then
        local dims; dims="$(file -b "$file" | grep -o '[0-9]* x [0-9]*' | head -1 | tr -d ' ' | tr x ' ')"
        echo "shot $name ok ${dims:-0 0} $file"
        rm -f "$file.err"
      else
        local why; why="$(tr '\n' ' ' < "$file.err" 2>/dev/null | cut -c1-160)"
        rm -f "$file" "$file.err"
        problem "$name: grim exited $rc${why:+ ($why)}, no screenshot"
        echo "shot $name fail grim exited $rc"
      fi
    done
  fi

  # What else the report needs from this moment.
  printf '%s\n' "$mons" > "$DIR/monitors.json"
  if [ "$mode" != "sidebar" ]; then
    hyprctl clients -j > "$DIR/clients.json" 2>/dev/null || problem "hyprctl clients failed: no window list"
  fi
  git -C "$HERE" rev-parse --short HEAD > "$DIR/commit" 2>/dev/null || echo "unknown" > "$DIR/commit"
  [ -n "$(git -C "$HERE" status --porcelain 2>/dev/null)" ] && sed -i 's/$/ (with local changes)/' "$DIR/commit"
  (omarchy-version 2>/dev/null || echo unknown) > "$DIR/omarchy"

  # The shell's warnings and errors from the last 2 minutes (every plugin runs in
  # the one quickshell process, so this is the sidebar's console too).
  local qpid="$PPID"
  [ "$(cat /proc/"$qpid"/comm 2>/dev/null)" = "quickshell" ] || qpid="$(pgrep -o -x quickshell)"
  local since; since="$(date -d "-$WINDOW_SECONDS seconds" '+%Y-%m-%d %H:%M:%S')"
  if [ -n "$qpid" ] && timeout 10 qs log --pid "$qpid" --no-color --log-times -t 4000 > "$DIR/qs.log" 2>/dev/null; then
    awk -v since="$since" '($1 " " substr($2, 1, 8)) >= since && ($3 == "WARN" || $3 == "ERROR" || $3 == "CRITICAL" || $3 == "FATAL")' "$DIR/qs.log" > "$DIR/sidebar.log"
    echo "warnings $(wc -l < "$DIR/sidebar.log")"
  else
    : > "$DIR/sidebar.log"
    problem "couldn't read the shell's log (qs log failed), so sidebar.log is empty"
    echo "warnings 0"
  fi
  rm -f "$DIR/qs.log"
}

# ---- save --------------------------------------------------------------------
save() {
  DIR="$1"; local meta="$2"; shift 2
  [ -d "$DIR" ] || { notify-send -a Sidebar -u critical "Bug report failed" "The captured data is gone ($DIR)."; exit 1; }
  printf '%s\n' "$@" > "$DIR/events.jsonl"
  printf '%s\n' "$meta" > "$DIR/meta.json"
  local stamp; stamp="$(basename "$DIR")"
  local mode; mode="$(cat "$DIR/mode" 2>/dev/null || echo desktop)"

  {
    echo "# Bug report · ${stamp/_/ }" | sed 's/\(..\)-\(..\)-\(..\)$/\1:\2:\3/'
    echo
    local desc; desc="$(jq -r '.description // ""' <<<"$meta")"
    echo "${desc:-_(no description)_}"
    echo
    if [ -s "$DIR/problems.txt" ]; then
      echo "## Problems"
      sed 's/^/- /' "$DIR/problems.txt"
      echo
    fi
    echo "## Versions"
    echo "- sidebar: $(cat "$DIR/commit")"
    echo "- omarchy: $(cat "$DIR/omarchy")"
    echo "- mode: $([ "$mode" = sidebar ] && echo "sidebar only" || echo "sidebar + desktop")"
    echo
    echo "## Sidebar state"
    jq -r '.state | to_entries[] | "- \(.key): \(.value | if type == "array" then (if length == 0 then "none" else join(", ") end) else tostring end)"' <<<"$meta"
    if [ -s "$DIR/clients.json" ]; then
      echo "- minimized: $(jq -r '[.[] | select(.workspace.name == "special:minimized") | .class] | if length == 0 then "none" else join(", ") end' "$DIR/clients.json")"
    fi
    echo
    echo "## Timeline"
    echo "- events.jsonl: $# events from the last 2 minutes"
    echo "- sidebar.log: $(wc -l < "$DIR/sidebar.log" 2>/dev/null || echo 0) warnings / errors"
    echo
    echo "## Monitors  (hyprctl monitors -j)"
    echo '```json'; cat "$DIR/monitors.json"; echo '```'
    if [ "$mode" != sidebar ] && [ -s "$DIR/clients.json" ]; then
      echo
      echo "## Windows  (hyprctl clients -j)"
      echo '```json'; cat "$DIR/clients.json"; echo '```'
    fi
  } > "$DIR/report.md"

  mkdir -p "$REPORTS"
  local out="$REPORTS/$stamp"
  mv "$DIR" "$out" || out="$DIR"
  rm -f "$out/mode" "$out/commit" "$out/omarchy"
  printf '%s' "$out" | wl-copy 2>/dev/null

  local nprob=0; [ -s "$out/problems.txt" ] && nprob="$(wc -l < "$out/problems.txt")"
  local title="Bug report saved" body="$out · path copied" urgency=normal
  if [ "$nprob" -gt 0 ]; then
    title="Bug report saved · $nprob problem$([ "$nprob" -gt 1 ] && echo s)"
    body="$(head -1 "$out/problems.txt"). · path copied"
    urgency=critical
  fi

  if [ "$(jq -r '.github // false' <<<"$meta")" = "true" ]; then
    local nid; nid="$(notify-send -a Sidebar -p -u "$urgency" "$title" "$body"$'\n'"Posting to GitHub…")"
    finish "$out" "$title" "$body" "$urgency" "$nid"
  else
    notify_done "$out" "$title" "$body" "$urgency" "" ""
  fi
}

# Post, then swap the "posting" notification for the result.
finish() {
  local out="$1" title="$2" body="$3" urgency="$4" nid="${5:-}"
  local url err
  if url="$(post "$out" 2>"$out/github-error.txt")"; then
    rm -f "$out/github-error.txt"
    notify_done "$out" "$title" "$body"$'\n'"Posted to GitHub: $url" "$urgency" "$nid" "$url"
  else
    err="$(tail -1 "$out/github-error.txt" 2>/dev/null)"
    notify_done "$out" "$title · not on GitHub" "$body"$'\n'"Couldn't post to GitHub${err:+: $err}" critical "$nid" "" retry
  fi
}

notify_done() {
  local out="$1" title="$2" body="$3" urgency="$4" nid="$5" url="${6:-}" retry="${7:-}"
  local args=(-a Sidebar -u "$urgency" -A open="Open folder")
  [ -n "$url" ] && args+=(-A issue="Open issue")
  [ -n "$retry" ] && args+=(-A retry="Try again")
  [ -n "$nid" ] && args+=(-r "$nid")
  local action; action="$(notify-send "${args[@]}" "$title" "$body")"
  case "$action" in
    open) xdg-open "$out" >/dev/null 2>&1 & ;;
    issue) xdg-open "$url" >/dev/null 2>&1 & ;;
    retry)
      local nid2; nid2="$(notify-send -a Sidebar -p "Bug report" "Posting to GitHub…")"
      finish "$out" "Bug report saved" "$out" normal "$nid2" ;;
  esac
}

# ---- post to GitHub ------------------------------------------------------------
# The files go in one commit on the repo's "bug-reports" branch (screenshots
# can't be attached to an issue from the command line); the issue links them.
post() {
  local out="$1" stamp; stamp="$(basename "$out")"
  [ -f "$out/report.md" ] || { echo "no report.md in $out" >&2; return 1; }
  command -v gh >/dev/null 2>&1 || { echo "gh isn't installed" >&2; return 1; }
  local url repo
  url="$(git -C "$HERE" remote get-url origin 2>/dev/null)"
  repo="$(sed -nE 's#^(https://|git@|ssh://git@)github\.com[:/]([^/]+/[^/]+)$#\2#p' <<<"$url" | sed 's/\.git$//')"
  [ -n "$repo" ] || { echo "the sidebar's git remote isn't on GitHub" >&2; return 1; }
  [ -f "$out/github.txt" ] && { cat "$out/github.txt"; return 0; }   # already posted

  local tmp; tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' RETURN
  local parent="" base=""
  parent="$(gh api "repos/$repo/git/ref/heads/$BRANCH" -q .object.sha 2>/dev/null)" || parent=""
  [ -n "$parent" ] && base="$(gh api "repos/$repo/git/commits/$parent" -q .tree.sha 2>/dev/null)"

  # one blob per file
  local entries="[]" f name sha
  for f in "$out"/*; do
    name="$(basename "$f")"
    case "$name" in report.md|events.jsonl|sidebar.log|monitors.json|clients.json|screen-*.png) ;; *) continue ;; esac
    base64 -w0 "$f" > "$tmp/b64"
    jq -n --rawfile c "$tmp/b64" '{content: $c, encoding: "base64"}' > "$tmp/blob.json"
    sha="$(gh api -X POST "repos/$repo/git/blobs" --input "$tmp/blob.json" -q .sha)" || { echo "uploading $name failed" >&2; return 1; }
    entries="$(jq -c --arg p "$stamp/$name" --arg s "$sha" '. + [{path: $p, mode: "100644", type: "blob", sha: $s}]' <<<"$entries")"
  done
  jq -n --argjson t "$entries" --arg b "$base" '{tree: $t} + (if $b == "" then {} else {base_tree: $b} end)' > "$tmp/tree.json"
  local tree commit
  tree="$(gh api -X POST "repos/$repo/git/trees" --input "$tmp/tree.json" -q .sha)" || { echo "creating the file tree failed" >&2; return 1; }
  jq -n --arg t "$tree" --arg p "$parent" --arg m "Bug report $stamp" '{message: $m, tree: $t, parents: (if $p == "" then [] else [$p] end)}' > "$tmp/commit.json"
  commit="$(gh api -X POST "repos/$repo/git/commits" --input "$tmp/commit.json" -q .sha)" || { echo "creating the commit failed" >&2; return 1; }
  if [ -n "$parent" ]; then
    gh api -X PATCH "repos/$repo/git/refs/heads/$BRANCH" -f sha="$commit" >/dev/null || { echo "updating the $BRANCH branch failed" >&2; return 1; }
  else
    gh api -X POST "repos/$repo/git/refs" -f ref="refs/heads/$BRANCH" -f sha="$commit" >/dev/null || { echo "creating the $BRANCH branch failed" >&2; return 1; }
  fi

  # the issue: the report without the big JSON dumps, screenshots inline, the rest linked
  local web="https://github.com/$repo/blob/$commit/$stamp"
  local desc; desc="$(jq -r '.description // ""' "$out/meta.json" 2>/dev/null)"
  {
    sed '/^## Monitors/,$d' "$out/report.md" | sed '1d'
    echo "## Screenshots"
    local any=0
    for f in "$out"/screen-*.png; do
      [ -e "$f" ] || continue
      name="$(basename "$f" .png)"; any=1
      echo "**${name#screen-}**"; echo; echo "![${name#screen-}]($web/$(basename "$f")?raw=true)"; echo
    done
    [ "$any" = 1 ] || { echo "_(none captured)_"; echo; }
    echo "## Last events"
    echo '<details><summary>last 40 of events.jsonl</summary>'; echo; echo '```'
    tail -40 "$out/events.jsonl"; echo '```'; echo '</details>'; echo
    if [ -s "$out/sidebar.log" ]; then
      echo '<details><summary>sidebar.log</summary>'; echo; echo '```'
      tail -60 "$out/sidebar.log" | cut -c1-300; echo '```'; echo '</details>'; echo
    fi
    echo "## Files"
    for f in report.md events.jsonl sidebar.log monitors.json clients.json; do
      [ -e "$out/$f" ] && echo "- [$f]($web/$f)"
    done
    echo
    echo "_Saved locally in \`~/${out#"$HOME"/}\`. Sent from the sidebar's Report a bug button._"
  } | head -c 60000 > "$tmp/body.md"

  local title="Bug: ${desc:-report from the sidebar}"
  [ ${#title} -gt 90 ] && title="${title:0:87}…"
  local when="${stamp/_/ }"; when="${when:0:13}:${when:14:2}:${when:17:2}"
  title="$title ($when)"
  local issue
  issue="$(gh issue create -R "$repo" --title "$title" --body-file "$tmp/body.md" --label bug 2>/dev/null)" \
    || issue="$(gh issue create -R "$repo" --title "$title" --body-file "$tmp/body.md")" \
    || { echo "creating the issue failed" >&2; return 1; }
  issue="$(tail -1 <<<"$issue")"
  echo "$issue" > "$out/github.txt"
  printf '\n## GitHub\n- issue: %s\n- files: %s\n' "$issue" "$web" >> "$out/report.md"
  echo "$issue"
}

case "${1:-}" in
  capture) shift; capture "$@" ;;
  discard) [ -n "${2:-}" ] && case "$2" in "$SCRATCH"/*) rm -rf -- "$2" ;; esac ;;
  save) shift; save "$@" ;;
  post) shift; post "$@" ;;
  *) echo "usage: bugreport.sh capture|discard|save|post …" >&2; exit 2 ;;
esac

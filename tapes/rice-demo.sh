#!/usr/bin/env bash
# Desktop walkthrough "tape": records one monitor while a scripted session opens a few terminals and Brave on an
# empty workspace, moves them around, flips the workspace between the scrolling, master and dwindle layouts and
# back, then opens walker and changes the wallpaper.
#
# VHS (tapes/dotfiles-demo.tape) can only record its own virtual terminal, so this is the same idea for the real
# desktop: a script of Type/Sleep-style steps, driven through Hyprland's IPC (hyprctl) and ydotool, filmed with
# wl-screenrec. ydotool sends real kernel key events; wtype does not work here, its virtual keymap makes Hyprland
# resolve SUPER+<key> binds to the wrong key (it triggered SUPER+Escape, the lock screen).
#
# Run it from a session you will not touch for about two minutes:
#   tapes/rice-demo.sh                 # or: just rice-demo
#   MON=DP-3 WS=2 tapes/rice-demo.sh   # another monitor / an empty workspace on it
#
# Isolation, learned the hard way: the tape never uses directional focus or window moves, because at a monitor's
# edge Hyprland carries them over to the neighbouring monitor and shuffles that monitor's windows. It focuses its own
# windows by address and only sends layout messages. Every step re-checks that no window that existed at the start
# has moved, closed or changed monitor, and that the focus is still on $MON; if anything differs it stops at once.
# Window addresses are reused by Hyprland once a window dies, so the tape remembers stable ids and resolves the
# address again whenever it needs one.
#
# What it changes while it runs, and restores on exit (also on failure or Ctrl+C): the focused monitor and
# workspace, notification Do Not Disturb (so no notification lands in the film), caffeine (so the screen does not
# lock), the windows it opened, the workspace's layout, and the wallpaper schedule (pinning a wallpaper clears the
# queued `at` jobs; the last step is "Resume hourly schedule").
#
# Output: $OUT_DIR/$NAME.mp4 and $NAME.gif (default ~/Videos/rice-demo.*).
set -euo pipefail

MON=${MON:-HDMI-A-1}
WS=${WS:-11}
URL=${URL:-https://github.com/heraldofsolace/nixos-config}
OUT_DIR=${OUT_DIR:-${XDG_VIDEOS_DIR:-$HOME/Videos}}
NAME=${NAME:-rice-demo}
MP4_WIDTH=${MP4_WIDTH:-1920}
GIF_WIDTH=${GIF_WIDTH:-1280}
GIF_FPS=${GIF_FPS:-15}

if ! command -v ydotool >/dev/null; then
  exec nix shell nixpkgs#ydotool -c "$0" "$@"
fi
for tool in hyprctl wl-screenrec ffmpeg gifski jq noctalia wezterm-gui brave; do
  command -v "$tool" >/dev/null || {
    echo "rice-demo: $tool not found" >&2
    exit 1
  }
done

PICKER=$(grep -o 'wallpaperPicker = "[^"]*/bin/wallpaper-picker"' "$HOME/.config/hypr/hyprland.lua" | head -1 | cut -d'"' -f2)
[ -x "${PICKER:-}" ] || PICKER=$(command -v wallpaper-picker) || {
  echo "rice-demo: wallpaper-picker not found" >&2
  exit 1
}

mkdir -p "$OUT_DIR"
WORK=$(mktemp -d -p "$OUT_DIR" .rice-demo.XXXXXX)
RAW="$WORK/raw.mp4"
WIN_IDS=() # stable ids of the windows the tape opened, in opening order
WIN_PIDS=() # and the processes behind them
REC_PID=""
YD_PID=""
export YDOTOOL_SOCKET="$WORK/ydotool.sock"

# ---------------------------------------------------------------- state

clients() { hyprctl clients -j; }
focused_monitor() { hyprctl monitors -j | jq -r '.[] | select(.focused) | .name'; }
# "stableId workspace monitor" for every window, sorted.
window_state() { clients | jq -r '.[] | "\(.stableId) \(.workspace.name) \(.monitor)"' | sort; }
address_of() { clients | jq -r --arg id "$1" '.[] | select((.stableId | tostring) == $id) | .address' | head -1; }

ORIG_MON=$(focused_monitor)
ORIG_WS=$(hyprctl monitors -j | jq -r --arg m "$MON" '.[] | select(.name == $m) | .activeWorkspace.name')
ORIG_DND=$(noctalia msg notification-dnd-status 2>/dev/null || echo off)
BASE_STATE=$(window_state)

# Stop the tape if it has touched anything that was there before it, or lost the focus to another monitor.
Guard() {
  local moved
  moved=$(comm -23 <(echo "$BASE_STATE") <(window_state))
  if [ -n "$moved" ]; then
    echo "rice-demo: stopping, windows that existed before the tape changed (id workspace monitor):" >&2
    echo "$moved" >&2
    exit 1
  fi
  if [ "$(focused_monitor)" != "$MON" ]; then
    echo "rice-demo: stopping, the focus left $MON" >&2
    exit 1
  fi
}

# ---------------------------------------------------------------- tape vocabulary

Sleep() {
  sleep "$1"
  Guard
}
Say() { printf '\n== %s\n' "$*"; }

# Dispatch a Hyprland Lua dispatcher, e.g. Hl 'hl.dsp.window.close({})'. Failures are ignored on purpose: a layout
# message with nowhere to go is an error to hyprctl, not to the tape.
Hl() { hyprctl dispatch "$1" >/dev/null || true; }
# Layout message for the active workspace's layout (swapcol r, mfact +0.1, togglesplit, ...).
Msg() { Hl "hl.dsp.layout(\"$1\")"; }
# Focus the Nth window the tape opened (1-based). Only ever a window on $MON, never a direction.
FocusWin() {
  local addr
  addr=$(address_of "${WIN_IDS[$(($1 - 1))]}")
  [ -n "$addr" ] && Hl "hl.dsp.focus({ window = \"address:$addr\" })"
  return 0
}
Resize() { Hl "hl.dsp.window.resize({ x = $1, y = $2, relative = true })"; }
# Switch the workspace's tiling layout: scrolling, master or dwindle.
Layout() { hyprctl eval "hl.workspace_rule({ workspace = \"$WS\", layout = \"$1\" })" >/dev/null; }

declare -A KEYCODE=([Escape]=1 [Return]=28 [Up]=103 [Down]=108)
# Key NAME [COUNT]: press a key COUNT times, a beat apart, so it reads on screen.
Key() {
  local i
  for ((i = 0; i < ${2:-1}; i++)); do
    Guard
    ydotool key "${KEYCODE[$1]}:1" "${KEYCODE[$1]}:0"
    sleep 0.55
  done
}
Type() {
  Guard
  ydotool type --key-delay 110 -- "$1"
}

stable_ids() { clients | jq -r '.[].stableId' | sort; }

# Spawn CMD... and wait for its window, which lands on the focused workspace (or a pinned one, see below). Remembers its
# stable id.
Spawn() {
  local before id="" i addr
  before=$(stable_ids)
  "$@" >/dev/null 2>&1 &
  for i in $(seq 1 100); do
    sleep 0.3
    id=$(comm -13 <(echo "$before") <(stable_ids) | head -1)
    [ -n "$id" ] && break
  done
  if [ -n "$id" ]; then
    # hyprland.lua pins some apps (browsers, chat, ...) to their own workspaces; bring the window to the demo one.
    addr=$(clients | jq -r --arg id "$id" '.[] | select((.stableId | tostring) == $id) | .address')
    Hl "hl.dsp.window.move({ workspace = \"$WS\", follow = false, window = \"address:$addr\" })"
    WIN_IDS+=("$id")
    WIN_PIDS+=("$(clients | jq -r --arg id "$id" '.[] | select((.stableId | tostring) == $id) | .pid')")
  else
    echo "rice-demo: no window appeared for: $*" >&2
    exit 1
  fi
}

# Walker is a layer surface; wait for it to close after an action.
WaitWalkerClosed() {
  local i
  for i in $(seq 1 20); do
    hyprctl layers -j | jq -e '[.. | .namespace? // empty | select(. == "walker")] | length == 0' >/dev/null && return 0
    sleep 0.3
  done
  Key Escape
}

# ---------------------------------------------------------------- cleanup

RESTORED=0
# Stop filming, close what the tape opened and hand the desktop back. Runs once, as early as possible.
restore() {
  local id addr pid
  [ "$RESTORED" = 1 ] && return 0
  RESTORED=1
  set +e
  if [ -n "$REC_PID" ] && kill -0 "$REC_PID" 2>/dev/null; then
    kill -INT "$REC_PID"
    wait "$REC_PID" 2>/dev/null
  fi
  REC_PID=""
  # Close only the windows the tape opened, resolved by stable id (an address may have been reused by now).
  for id in "${WIN_IDS[@]}"; do
    addr=$(address_of "$id")
    [ -n "$addr" ] && Hl "hl.dsp.window.close({ window = \"address:$addr\" })"
  done
  sleep 1.5
  # A window that ignored the close request (wezterm sometimes does) goes down with its own process.
  for pid in "${WIN_PIDS[@]}"; do
    kill "$pid" 2>/dev/null
  done
  sleep 1
  Layout scrolling
  hyprctl dispatch "hl.dsp.focus({ workspace = \"$ORIG_WS\" })" >/dev/null 2>&1
  hyprctl dispatch "hl.dsp.focus({ monitor = \"$ORIG_MON\" })" >/dev/null 2>&1
  noctalia msg caffeine-disable >/dev/null 2>&1
  [ "$ORIG_DND" = "on" ] || noctalia msg notification-dnd-set false >/dev/null 2>&1
  [ -n "$YD_PID" ] && kill "$YD_PID" 2>/dev/null
  set -e
}
cleanup() {
  local status=$?
  trap - EXIT INT TERM
  restore
  if [ "$status" -eq 0 ]; then
    rm -rf "$WORK"
  else
    echo "rice-demo: failed (exit $status); the raw recording is kept in $WORK" >&2
  fi
}
trap cleanup EXIT INT TERM

# ---------------------------------------------------------------- the tape

Say "setup"
noctalia msg notification-show "Rice demo" "Recording $MON in 8 seconds. Hands off the keyboard and mouse for about two minutes." >/dev/null
sleep 8
ydotoold --socket-path="$YDOTOOL_SOCKET" --socket-perm=0600 >/dev/null 2>&1 &
YD_PID=$!
noctalia msg caffeine-enable >/dev/null
noctalia msg notification-dnd-set true >/dev/null
noctalia msg notification-clear-active >/dev/null
# The one deliberate focus change: onto the demo workspace of the monitor being filmed.
Hl "hl.dsp.focus({ monitor = \"$MON\" })"
Hl "hl.dsp.focus({ workspace = \"$WS\" })"
Layout scrolling
sleep 2
Guard

Say "recording $MON"
wl-screenrec -o "$MON" --no-cursor -f "$RAW" >/dev/null 2>&1 &
REC_PID=$!
Sleep 3

Say "open a few windows (scrolling layout: each one becomes a column)"
# A terminal opens as a tmux session (see bash.nix), so the program is typed into it rather than passed as an
# argument. --always-new-process keeps the tape's windows out of any wezterm you already have running.
for program in fastfetch btop clock-rs; do
  Spawn wezterm-gui start --always-new-process
  Sleep 1.5
  Type "$program"
  Key Return
  Sleep 2
done
Spawn brave --user-data-dir="$WORK/brave" --no-first-run --no-default-browser-check --new-window "$URL"
Sleep 5

Say "scrolling: walk the columns, reorder and resize them"
for n in 1 2 3 4 3 2 1 2; do
  FocusWin "$n"
  Sleep 1.3
done
Msg "swapcol r"
Sleep 1.4
Msg "swapcol r"
Sleep 1.4
Msg "swapcol l"
Sleep 1.4
Msg "colresize +conf"
Sleep 1.2
Msg "colresize +conf"
Sleep 1.4
FocusWin 4
Sleep 2

Say "master layout"
Layout master
Sleep 3
Msg "swapwithmaster"
Sleep 1.6
Msg "cyclenext"
Sleep 1.4
Msg "swapwithmaster"
Sleep 1.6
for _ in 1 2 3; do
  Msg "mfact +0.05"
  Sleep 0.6
done
for _ in 1 2 3; do
  Msg "mfact -0.05"
  Sleep 0.6
done
Msg "orientationcycle"
Sleep 2
Msg "orientationcycle"
Sleep 2
Msg "orientationleft"
Sleep 1.5

Say "dwindle layout"
Layout dwindle
Sleep 3
FocusWin 2
Sleep 1.2
Msg "togglesplit"
Sleep 1.8
FocusWin 3
Sleep 1.2
Msg "swapsplit"
Sleep 1.6
Resize 160 0
Sleep 1.2
Resize -160 0
Sleep 1.6
FocusWin 1
Msg "togglesplit"
Sleep 2

Say "back to scrolling"
Layout scrolling
Sleep 3
for n in 1 2 3 4; do
  FocusWin "$n"
  Sleep 1.3
done
Msg "swapcol l"
Sleep 2

Say "walker: launcher"
walker >/dev/null 2>&1 &
Sleep 1.5
Type "wez"
Sleep 2
Key Escape
Sleep 1

Say "walker: change wallpapers"
for downs in 3 7 4; do
  "$PICKER" menu >/dev/null 2>&1 &
  Sleep 1.8
  Key Return # Pin one wallpaper now
  Sleep 1.8
  Key Down "$downs" # thumbnails and a large preview follow the selection
  Sleep 0.6
  Key Return
  WaitWalkerClosed
  Sleep 3.5
done

Say "restore the hourly schedule"
"$PICKER" menu >/dev/null 2>&1 &
Sleep 1.8
Key Down 2 # Resume hourly schedule
Key Return
WaitWalkerClosed
Sleep 3

Say "stop recording, hand the desktop back"
restore

Say "encode"
ffmpeg -loglevel error -y -i "$RAW" -vf "scale=$MP4_WIDTH:-2" -c:v libx264 -crf 20 -preset slow -pix_fmt yuv420p \
  "$OUT_DIR/$NAME.mp4"
ffmpeg -loglevel error -y -i "$RAW" -vf "fps=$GIF_FPS,scale=$GIF_WIDTH:-2" -pix_fmt yuv444p -f yuv4mpegpipe - |
  gifski --quiet --fps "$GIF_FPS" --width "$GIF_WIDTH" --quality 85 -o "$OUT_DIR/$NAME.gif" -

Say "done"
ls -lh "$OUT_DIR/$NAME.mp4" "$OUT_DIR/$NAME.gif"

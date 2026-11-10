#!/usr/bin/env bash
# Applies a wallpaper with awww (animated transition) and remembers it.
#
#   apply.sh /path/to/image     apply this image
#   apply.sh --restore          bring back the last image (use at login)
#
# Errors go to ~/.cache/wallpaper-picker/apply.log when not run from a terminal.
set -euo pipefail

CACHE="$HOME/.cache/wallpaper-picker"
CURRENT="$CACHE/current"
LOG="$CACHE/apply.log"
mkdir -p "$CACHE"
if [ ! -t 2 ]; then
  exec >>"$LOG" 2>&1
fi

# Starts awww-daemon if it isn't running, and waits until it answers.
ensure_daemon() {
  if awww query >/dev/null 2>&1; then
    return 0
  fi
  setsid awww-daemon >/dev/null 2>&1 &
  for _ in $(seq 30); do
    if awww query >/dev/null 2>&1; then
      return 0
    fi
    sleep 0.2
  done
  echo "$(date '+%F %T') awww-daemon did not answer" >&2
  return 1
}

if [ "${1:-}" = "--restore" ]; then
  ensure_daemon
  awww restore
  exit 0
fi

img="${1:?usage: apply.sh <image> | --restore}"
if [ ! -f "$img" ]; then
  echo "$(date '+%F %T') not a file: $img" >&2
  exit 1
fi

ensure_daemon
awww img "$img" --transition-type any --transition-fps 60 --transition-duration .5
printf '%s\n' "$img" > "$CURRENT"

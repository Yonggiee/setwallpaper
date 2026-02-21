#!/usr/bin/env bash
# =============================================================================
# DISCLAIMER: This script is a harmless prank intended for coworkers who forget
# to lock their computers. It simply changes the desktop wallpaper. There are no
# ill intentions — just a friendly reminder to lock your screen! :)
# Use responsibly. Not intended for unauthorized access to any system.
# =============================================================================
set -euo pipefail

# Default wallpaper URLs (rotates through these in order)
DEFAULT_URLS=(
  "https://img.freepik.com/free-photo/gay-couple-sharing-kiss-outdoors-city_23-2150352149.jpg?semt=ais_hybrid&w=740&q=80"
  "https://thumbs.dreamstime.com/b/gay-couple-kissing-13200350.jpg"
  "https://static.vecteezy.com/system/resources/thumbnails/026/593/658/small_2x/happy-gay-couple-kissing-in-the-park-lgbt-gay-couple-concept-photo.jpg"
  "https://static.vecteezy.com/system/resources/thumbnails/058/563/493/small/loving-gay-couple-sharing-kiss-outdoors-photo.jpg"
)
DEFAULT_INTERVAL=60

PIDFILE="${HOME}/.setwallpaper.pid"

stop_daemon() {
  if [ -f "$PIDFILE" ]; then
    pid=$(cat "$PIDFILE")
    if kill -0 "$pid" 2>/dev/null; then
      kill "$pid"
      echo "Stopped setwallpaper (pid $pid)"
    else
      echo "Process $pid is not running"
    fi
    rm -f "$PIDFILE"
  else
    echo "No running setwallpaper found"
  fi
}

set_wallpaper() {
  local img="$1"
  osascript -e "tell application \"Finder\" to set desktop picture to POSIX file \"$img\""
}

run_loop() {
  local interval="$1"
  shift
  local urls=("$@")
  local count=${#urls[@]}
  local index=0

  while true; do
    local url="${urls[$index]}"
    tmpfile=$(mktemp "${TMPDIR:-/tmp}/wallpaper_XXXXXX")
    mv "$tmpfile" "${tmpfile}.jpg"
    tmpfile="${tmpfile}.jpg"
    if curl -fsSL -L -o "$tmpfile" "$url"; then
      set_wallpaper "$tmpfile"
      sleep 1
      rm -f "$tmpfile"
    else
      echo "Failed to download image: $url" >&2
      rm -f "$tmpfile"
    fi
    index=$(( (index + 1) % count ))
    sleep "$interval"
  done
}

# Handle stop command
if [ "${1:-}" = "stop" ]; then
  stop_daemon
  exit 0
fi

# Parse arguments: all args except the last are URLs, last numeric arg is interval
# If no args, use defaults
if [ $# -eq 0 ]; then
  URLS=("${DEFAULT_URLS[@]}")
  INTERVAL="$DEFAULT_INTERVAL"
else
  # Check if last argument is a number (interval)
  last_arg="${!#}"
  if [[ "$last_arg" =~ ^[0-9]+$ ]] && [ $# -gt 1 ]; then
    INTERVAL="$last_arg"
    URLS=("${@:1:$#-1}")
  else
    INTERVAL="$DEFAULT_INTERVAL"
    URLS=("$@")
  fi
fi

# Stop any existing instance
if [ -f "$PIDFILE" ]; then
  old_pid=$(cat "$PIDFILE")
  kill "$old_pid" 2>/dev/null || true
  rm -f "$PIDFILE"
fi

# Start background loop
run_loop "$INTERVAL" "${URLS[@]}" &
BG_PID=$!
disown "$BG_PID"
echo "$BG_PID" > "$PIDFILE"

echo "setwallpaper running (pid $BG_PID)"
echo "  URLs:     ${#URLS[@]} image(s)"
for u in "${URLS[@]}"; do
  echo "            - $u"
done
echo "  Interval: ${INTERVAL}s"
echo "  Stop with: curl -fsSL <raw-url> | bash -s -- stop"

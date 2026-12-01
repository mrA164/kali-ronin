#!/bin/bash
# Smoke test: start niri nested under X (DISPLAY=:0) and check that the
# bar layer appears. Needs niri in PATH and a running X session.
# Start niri nested under X (DISPLAY=:0) and run the bar inside it.
export PATH="$HOME/.local/bin:$PATH"
LOG=${TMPDIR:-/tmp}/ronin-nested-session.log
rm -f "$LOG"
DISPLAY=:0 niri -c "$HOME/.config/niri/config.kdl" >"$LOG" 2>&1 &
NIRI_PID=$!
for _ in $(seq 1 40); do
  SOCK=$(ls -t /run/user/1000/niri.wayland-*.sock 2>/dev/null | head -1)
  WL=$(grep -oE 'listening on Wayland socket: wayland-[0-9]+' "$LOG" | tail -1 | awk '{print $NF}')
  [ -n "$SOCK" ] && [ -n "$WL" ] && break
  sleep 0.5
done
echo "niri pid=$NIRI_PID wl=$WL sock=$SOCK"
export NIRI_SOCKET="$SOCK" WAYLAND_DISPLAY="$WL"
unset DISPLAY
niri msg --json outputs | head -c 200; echo
(cd "$HOME/kali-ronin/config/quickshell/ronin" && timeout 20 qs -p . >${TMPDIR:-/tmp}/ronin-qs.log 2>&1 &)
sleep 8
echo "--- layers ---"; niri msg --json layers 2>&1 | head -c 800; echo
echo "--- windows ---"; niri msg --json windows 2>&1 | head -c 300; echo
kill $NIRI_PID 2>/dev/null

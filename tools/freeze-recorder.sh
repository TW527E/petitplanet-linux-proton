#!/usr/bin/env bash
# Diagnostic: record what happens around a "frozen after cutscene" event.
# Logs Hyprland events plus, once per second, the game's window state and
# whether its render thread is still burning CPU / the GPU is busy.
#   tools/freeze-recorder.sh [outfile]      (Ctrl+C to stop)
set -u
command -v socat >/dev/null || { echo "freeze-recorder: missing dependency: socat" >&2; exit 1; }
command -v jq >/dev/null || { echo "freeze-recorder: missing dependency: jq" >&2; exit 1; }
OUT="${1:-$HOME/Games/PetitPlanet/logs/freeze-$(date +%Y%m%d-%H%M%S).log}"
SOCK="${XDG_RUNTIME_DIR:-}/hypr/${HYPRLAND_INSTANCE_SIGNATURE:-}/.socket2.sock"
[[ -S "$SOCK" ]] || { echo "freeze-recorder: Hyprland socket not found: $SOCK" >&2; exit 1; }
mkdir -p "$(dirname "$OUT")"
echo "recording to $OUT"

socat -u "UNIX-CONNECT:$SOCK" - | while IFS= read -r l; do
  printf '%(%T)T EV %s\n' -1 "$l"
done >> "$OUT" &
EVPID=$!
trap 'kill $EVPID 2>/dev/null; exit' INT TERM EXIT

while :; do
  pid=$(pgrep -f 'PetitPlanet\.exe' | head -n1)
  if [[ -n "$pid" ]]; then
    win=$(hyprctl clients -j | jq -c --argjson p "$pid" \
      '[.[]|select(.pid==$p)|{t:.title,fs:.fullscreen,fc:.fullscreenClient,fl:.floating,sz:.size,ws:.workspace.name,hid:.hidden,map:.mapped}]')
    cpu=$(ps -o %cpu= -p "$pid" | tr -d ' ')
    gpu=$(nvidia-smi --query-gpu=utilization.gpu --format=csv,noheader,nounits 2>/dev/null | head -n1)
    printf '%(%T)T ST cpu=%s gpu=%s%% active=%s win=%s\n' -1 "$cpu" "$gpu" \
      "$(hyprctl activewindow -j | jq -r .class)" "$win" >> "$OUT"
  fi
  sleep 1
done

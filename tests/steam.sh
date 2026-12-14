#!/usr/bin/env bash
# Check the shortcut and standalone launches at the umu boundary, without Steam or Wine.
set -euo pipefail

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
export home="$tmp/Petit Planet"
hyp="$home/prefix/drive_c/Program Files/HoYoPlay"
mkdir -p "$hyp" "$home/runtime/umu" "$home/runtime/GE-Proton-test/files/bin"
touch "$hyp/launcher.exe"
ln -s /bin/true "$home/runtime/GE-Proton-test/files/bin/wine"
install -m 0755 "$(dirname "$0")/../petitplanet.sh" "$home/petitplanet.sh"
cat > "$home/runtime/umu/umu-run" <<'EOF'
#!/usr/bin/env bash
set -eu
[[ $GAMEID == "$expected" ]]
[[ ${PROTON_ENABLE_WAYLAND:-0} == "$wayland" ]]
[[ $WINEPREFIX == "$home/prefix" && $1 == "$WINEPREFIX/drive_c/Program Files/HoYoPlay/launcher.exe" ]]
EOF
chmod +x "$home/runtime/umu/umu-run"

unset PETIT_HOME PETIT_PROTON PETIT_GAME_DIR PETIT_WAYLAND SteamGameId PROTON_ENABLE_WAYLAND
export WAYLAND_DISPLAY=wayland-test
# Standalone: native Wayland. From Steam: XWayland unless PETIT_WAYLAND is set.
expected=umu-0 wayland=1 "$home/petitplanet.sh"
SteamGameId=9541489947991605248 expected=umu-9541489947991605248 wayland=0 "$home/petitplanet.sh"
SteamGameId=9541489947991605248 PETIT_WAYLAND=1 expected=umu-9541489947991605248 wayland=1 "$home/petitplanet.sh"
SteamGameId=invalid expected=umu-0 wayland=1 "$home/petitplanet.sh"
SteamGameId=0 expected=umu-0 wayland=1 "$home/petitplanet.sh"
PETIT_WAYLAND=0 expected=umu-0 wayland=0 "$home/petitplanet.sh"

#!/usr/bin/env bash
# Petit Planet (星布谷地) — self-contained Proton launcher
#
# Everything lives in $PETIT_HOME: a pinned umu + GE-Proton and a dedicated
# prefix. The game itself goes to $PETIT_GAME_DIR (can be another drive).
#
#   petitplanet.sh                 start HoYoPlay (installs it first if needed)
#   petitplanet.sh install [exe]   install / reinstall HoYoPlay from the official installer
#   petitplanet.sh run <exe> …     run any exe inside this prefix
#   petitplanet.sh tricks <verb>…  run winetricks inside this prefix
#   petitplanet.sh kill            kill every process in this prefix
#   petitplanet.sh trace           start HoYoPlay with Wine focus/window logging
#   petitplanet.sh info            show paths and versions
set -euo pipefail

# Print the highest-versioned existing path among the arguments (glob results).
latest() { local p; for p in "$@"; do if [[ -e $p ]]; then printf '%s\n' "$p"; fi; done | sort -V | tail -n1; }
# Print the newest version-numbered folder name in $1 (e.g. 1.20.1.392).
hyp_version() {
  local d
  for d in "$1"/*/; do
    d="${d%/}"; d="${d##*/}"
    if [[ $d =~ ^[0-9]+(\.[0-9]+)+$ ]]; then printf '%s\n' "$d"; fi
  done | sort -V | tail -n1
}

SELF="$(readlink -f "$0")"
PETIT_HOME="${PETIT_HOME:-$(cd "$(dirname "$SELF")" && pwd)}"
# shellcheck source=/dev/null  # written by setup.sh at install time
[[ -f "$PETIT_HOME/petitplanet.env" ]] && source "$PETIT_HOME/petitplanet.env"

PETIT_GAME_DIR="${PETIT_GAME_DIR:-$PETIT_HOME/games}"
PETIT_INSTALLER="${PETIT_INSTALLER:-$PETIT_HOME/installer/HoYoPlay_install.exe}"
PETIT_PROTON="${PETIT_PROTON:-$(latest "$PETIT_HOME"/runtime/GE-Proton*)}"

export WINEPREFIX="$PETIT_HOME/prefix"      # umu/Proton compatdata; pfx is a link back to itself
export PROTONPATH="$PETIT_PROTON"
export GAMEID="umu-0"
export STORE="none"
export PROTON_ENABLE_NVAPI=1                # NVIDIA: DLSS / Reflex
export PROTON_LOG_DIR="$PETIT_HOME/logs"
# Native Wayland (winewayland) instead of XWayland. On NVIDIA + XWayland the
# game's DXVK swapchain can stall after cutscenes until the window is hidden
# and shown again (e.g. by switching workspaces); presenting straight to the
# Wayland compositor avoids that path. PETIT_WAYLAND=0 falls back to XWayland.
if [[ "${PETIT_WAYLAND:-1}" == 1 && -n "${WAYLAND_DISPLAY:-}" ]]; then
  export PROTON_ENABLE_WAYLAND=1
  # Host input methods (fcitx5/ibus) via zwp_text_input_v3 — opt-in in winewayland.
  export WAYLANDDRV_IME="${WAYLANDDRV_IME:-1}"
fi
# Let the Steam Linux Runtime container read and write the game's drive.
export PRESSURE_VESSEL_FILESYSTEMS_RW="$PETIT_GAME_DIR${PRESSURE_VESSEL_FILESYSTEMS_RW:+:$PRESSURE_VESSEL_FILESYSTEMS_RW}"

UMU="$PETIT_HOME/runtime/umu/umu-run"
WINE="$PROTONPATH/files/bin/wine"
WINESERVER="$PROTONPATH/files/bin/wineserver"
HYP_DIR="$WINEPREFIX/drive_c/Program Files/HoYoPlay"
HYP_WIN='C:\Program Files\HoYoPlay'

die() { echo "petitplanet: $*" >&2; exit 1; }
[[ -x "$UMU" && -n "$PROTONPATH" && -x "$WINE" ]] || die "runtime incomplete, run setup.sh first"

# HoYoPlay installs games to C:\Program Files\HoYoPlay\games by default.
# Make that a link to $PETIT_GAME_DIR so "Get Game" with the default path
# lands on the other drive.
link_game_dir() {
  mkdir -p "$PETIT_GAME_DIR"
  [[ -d "$HYP_DIR" ]] || return 0
  local link="$HYP_DIR/games"
  if [[ -e "$link" && ! -L "$link" ]]; then
    echo "petitplanet: warning: $link is a real directory, games will not go to $PETIT_GAME_DIR" >&2
    return 0
  fi
  [[ "$(readlink "$link" 2>/dev/null)" == "$PETIT_GAME_DIR" ]] || ln -sfn "$PETIT_GAME_DIR" "$link"
}

# The official installer fails to unpack under Wine ("Failed to unzip file"),
# but the installer is just a 7z container, so unpack it from Linux instead.
install_hoyoplay() {
  local exe="${1:-$PETIT_INSTALLER}"
  [[ -f "$exe" ]] || die "installer not found: $exe"
  command -v 7z >/dev/null || die "7z is required (Arch: pacman -S 7zip)"
  if [[ ! -f "$WINEPREFIX/system.reg" ]]; then
    echo "creating prefix…"
    "$UMU" "" >/dev/null 2>&1 || true
  fi
  mkdir -p "$HYP_DIR"
  7z x -y "$exe" -o"$HYP_DIR" >/dev/null
  local ver
  ver="$(hyp_version "$HYP_DIR")"
  [[ -n "$ver" ]] || die "unexpected installer contents (no version folder)"
  cp -f "$HYP_DIR/$ver/launcher.exe" "$HYP_DIR/launcher.exe"
  WINEPREFIX="$WINEPREFIX" WINEDEBUG=-all "$WINE" reg add \
    'HKLM\Software\Microsoft\Windows\CurrentVersion\Uninstall\HYP_1_0_global' \
    /v InstallPath /t REG_SZ /d "$HYP_WIN" /f >/dev/null
  WINEPREFIX="$WINEPREFIX" "$WINESERVER" -w
  link_game_dir
  echo "HoYoPlay $ver installed to $HYP_DIR (games -> $PETIT_GAME_DIR)"
}

case "${1:-}" in
  install) shift; install_hoyoplay "${1:-}" ;;
  run)     shift; link_game_dir; exec "$UMU" "$@" ;;
  tricks)  shift; exec "$UMU" winetricks "$@" ;;
  kill)    WINEPREFIX="$WINEPREFIX" "$WINESERVER" -k 2>/dev/null || true ;;
  trace)
    # Diagnose focus problems: Wine logs focus events (+event) and window
    # activation/focus changes (+win) to $PETIT_HOME/logs/steam-*.log.
    export PROTON_LOG="+event,+win"
    [[ -f "$HYP_DIR/launcher.exe" ]] || install_hoyoplay
    link_game_dir
    exec "$UMU" "$HYP_DIR/launcher.exe"
    ;;
  info)
    printf 'PETIT_HOME     %s\nPETIT_GAME_DIR %s\nProton         %s\numu            %s\nHoYoPlay       %s\nWayland        %s\n' \
      "$PETIT_HOME" "$PETIT_GAME_DIR" "$(cat "$PROTONPATH/version" 2>/dev/null)" \
      "$("$UMU" --version 2>&1 | head -n1)" \
      "$(v="$(hyp_version "$HYP_DIR")"; echo "${v:-not installed}")" \
      "$([[ "${PROTON_ENABLE_WAYLAND:-0}" == 1 ]] && echo "native (IME=${WAYLANDDRV_IME:-0})" || echo XWayland)"
    ;;
  "")
    [[ -f "$HYP_DIR/launcher.exe" ]] || install_hoyoplay
    link_game_dir
    exec "$UMU" "$HYP_DIR/launcher.exe"
    ;;
  *) die "usage: $0 [install [exe]|run <exe>|tricks <verb>|kill|trace|info]" ;;
esac

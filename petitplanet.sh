#!/usr/bin/env bash
# Petit Planet (星布谷地) — self-contained Proton launcher
#
# Everything lives in $PETIT_HOME: a pinned umu + GE-Proton and a dedicated
# prefix. The game itself goes to $PETIT_GAME_DIR (default: $PETIT_HOME/games).
#
#   petitplanet.sh                 start HoYoPlay (installs it first if needed)
#   petitplanet.sh update          pull repo updates and refresh launcher/runtime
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

ALLOW_ROOT="${PETIT_ALLOW_ROOT:-0}"
if [[ "${1:-}" == "--allow-root" ]]; then
  ALLOW_ROOT=1
  shift
fi

SELF="$(readlink -f "$0")"
PETIT_HOME="${PETIT_HOME:-${SELF%/*}}"
_override_game_dir="${PETIT_GAME_DIR:-}"
_override_proton="${PETIT_PROTON:-}"
_override_repo="${PETIT_REPO:-}"
# shellcheck source=/dev/null  # written by setup.sh at install time
[[ -f "$PETIT_HOME/petitplanet.env" ]] && source "$PETIT_HOME/petitplanet.env"
[[ -n "$_override_game_dir" ]] && PETIT_GAME_DIR="$_override_game_dir"
[[ -n "$_override_proton" ]] && PETIT_PROTON="$_override_proton"
[[ -n "$_override_repo" ]] && PETIT_REPO="$_override_repo"
if [[ "$ALLOW_ROOT" == 1 ]]; then
  PETIT_ALLOW_ROOT=1
fi

die() { echo "petitplanet: $*" >&2; exit 1; }

if [[ $EUID -eq 0 && "${PETIT_ALLOW_ROOT:-0}" != 1 ]]; then
  cat >&2 <<EOF
petitplanet: running as root (HOME=$HOME) is not recommended — Wine/Proton and umu
are meant to run as a regular user, and root runs will store runtime data under $HOME.
Re-run without sudo, or pass --allow-root (or set PETIT_ALLOW_ROOT=1) to continue anyway.
EOF
  exit 1
fi

update_self() {
  local repo="${PETIT_REPO:-}"
  [[ -n "$repo" && -f "$repo/setup.sh" ]] \
    || die "repo path not set or missing; run 'git pull && ./setup.sh --update' from your cloned repo (or set PETIT_REPO)"
  if command -v git >/dev/null && git -C "$repo" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    echo "updating repo: $repo"
    git -C "$repo" pull --ff-only
  fi
  exec env PETIT_ALLOW_ROOT="${PETIT_ALLOW_ROOT:-0}" "$repo/setup.sh" --update --home "$PETIT_HOME" "$@"
}

if [[ "${1:-}" == "update" ]]; then
  shift
  update_self "$@"
fi

PETIT_GAME_DIR="${PETIT_GAME_DIR:-$PETIT_HOME/games}"
PETIT_INSTALLER="${PETIT_INSTALLER:-$PETIT_HOME/installer/HoYoPlay_install.exe}"
PETIT_PROTON="${PETIT_PROTON:-$(latest "$PETIT_HOME"/runtime/GE-Proton*)}"

export WINEPREFIX="$PETIT_HOME/prefix"      # umu/Proton compatdata; pfx is a link back to itself
export PROTONPATH="$PETIT_PROTON"
# umu derives SteamGameId from GAMEID. Keep the full shortcut ID for Steam Input.
export GAMEID="umu-0"
if [[ ${SteamGameId:-} =~ ^[0-9]+$ ]]; then
  GAMEID="umu-$SteamGameId"
fi
export STORE="none"
export PROTON_ENABLE_NVAPI=1                # NVIDIA: DLSS / Reflex
export PROTON_LOG_DIR="$PETIT_HOME/logs"
# Start games through Proton's steam.exe instead of umu.exe. Since Dec 2026 the
# game's protection module (mhypbase.dll) crashes on startup when umu.exe is the
# parent process, before the graphics device is created.
export UMU_USE_STEAM=1
# Native Wayland (winewayland) instead of XWayland. On NVIDIA + XWayland the
# game's DXVK swapchain can stall after cutscenes until the window is hidden
# and shown again (e.g. by switching workspaces); presenting straight to the
# Wayland compositor avoids that path. PETIT_WAYLAND=0 falls back to XWayland.
# Steam only applies a shortcut's Steam Input layout while it sees the game
# window focused, and it cannot see native Wayland windows. Launched from Steam,
# default to XWayland; PETIT_WAYLAND=1 in the launch options overrides this.
if [[ -z ${PETIT_WAYLAND:-} && ${SteamGameId:-} =~ ^[1-9][0-9]*$ ]]; then
  PETIT_WAYLAND=0
fi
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

[[ -x "$UMU" && -n "$PROTONPATH" && -x "$WINE" ]] || die "runtime incomplete, run setup.sh first"

# HoYoPlay installs games to C:\Program Files\HoYoPlay\games by default.
# Make that a link to $PETIT_GAME_DIR so "Get Game" with the default path
# lands in $PETIT_GAME_DIR (even if it is on another drive).
link_game_dir() {
  [[ -d "$PETIT_GAME_DIR" ]] || mkdir -p "$PETIT_GAME_DIR"
  [[ -d "$HYP_DIR" ]] || return 0
  local link="$HYP_DIR/games"
  if [[ -e "$link" && ! -L "$link" ]]; then
    echo "petitplanet: warning: $link is a real directory, games will not go to $PETIT_GAME_DIR" >&2
    return 0
  fi
  [[ -L "$link" && "$(readlink "$link" 2>/dev/null || true)" == "$PETIT_GAME_DIR" ]] || ln -sfn "$PETIT_GAME_DIR" "$link"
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
    umu_ver="$("$UMU" --version 2>&1 || true)"
    umu_ver="${umu_ver%%$'\n'*}"
    printf 'PETIT_HOME     %s\nPETIT_GAME_DIR %s\nPETIT_REPO     %s\nProton         %s\numu            %s\nHoYoPlay       %s\nWayland        %s\n' \
      "$PETIT_HOME" "$PETIT_GAME_DIR" "${PETIT_REPO:-not set}" \
      "$(cat "$PROTONPATH/version" 2>/dev/null || echo unknown)" \
      "$umu_ver" \
      "$(v="$(hyp_version "$HYP_DIR")"; echo "${v:-not installed}")" \
      "$([[ "${PROTON_ENABLE_WAYLAND:-0}" == 1 ]] && echo "native (IME=${WAYLANDDRV_IME:-0})" || echo XWayland)"
    ;;
  "")
    [[ -f "$HYP_DIR/launcher.exe" ]] || install_hoyoplay
    link_game_dir
    exec "$UMU" "$HYP_DIR/launcher.exe"
    ;;
  *) die "usage: $0 [--allow-root] [update|install [exe]|run <exe>|tricks <verb>|kill|trace|info]" ;;
esac

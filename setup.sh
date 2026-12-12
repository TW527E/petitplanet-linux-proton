#!/usr/bin/env bash
# Build a self-contained Proton environment for Petit Planet (星布谷地).
#
#   ./setup.sh --installer ~/Downloads/PetitPlanet_install_xxx.exe \
#              [--home ~/Games/PetitPlanet] [--game-dir /mnt/data/Games/PetitPlanet] \
#              [--no-desktop] [--no-install]
set -euo pipefail

# Print the highest-versioned existing path among the arguments (glob results).
latest() { local p; for p in "$@"; do if [[ -e $p ]]; then printf '%s\n' "$p"; fi; done | sort -V | tail -n1; }

# Pinned versions — bump deliberately, never "latest".
UMU_VERSION="1.4.4"
UMU_SHA256="eb590691841f7fad3fc3ad8fd5db4ccb87849fe7948e62b28ece7a4ee48cc851"
PROTON_TAG="GE-Proton11-16"   # sha512 is verified against the release's .sha512sum

REPO="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
HOME_DIR="$HOME/Games/PetitPlanet"
GAME_DIR=""
INSTALLER=""
DESKTOP=1
DO_INSTALL=1

usage() { sed -n '2,7p' "$0" | sed 's/^# \{0,1\}//'; exit "${1:-0}"; }
while [[ $# -gt 0 ]]; do
  case "$1" in
    --installer) [[ -f "$2" ]] || { echo "installer not found: $2" >&2; exit 2; }
                 INSTALLER="$(readlink -f "$2")"; shift 2 ;;
    --home)      HOME_DIR="$2"; shift 2 ;;
    --game-dir)  GAME_DIR="$2"; shift 2 ;;
    --proton)    PROTON_TAG="$2"; shift 2 ;;
    --no-desktop) DESKTOP=0; shift ;;
    --no-install) DO_INSTALL=0; shift ;;
    -h|--help)   usage 0 ;;
    *) echo "unknown option: $1" >&2; usage 2 ;;
  esac
done
HOME_DIR="$(mkdir -p "$HOME_DIR" && cd "$HOME_DIR" && pwd)"
GAME_DIR="${GAME_DIR:-$HOME_DIR/games}"

step() { printf '\n\033[1;36m==> %s\033[0m\n' "$*"; }
need() { command -v "$1" >/dev/null || { echo "missing dependency: $1 ($2)" >&2; exit 1; }; }
need curl curl; need tar tar; need 7z 7zip; need python3 python
[[ -n "$INSTALLER" || -f "$HOME_DIR/installer/HoYoPlay_install.exe" || $DO_INSTALL -eq 0 ]] \
  || { echo "--installer is required on first setup" >&2; exit 2; }

mkdir -p "$HOME_DIR"/{runtime,logs,installer} "$GAME_DIR"
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT

step "umu-launcher $UMU_VERSION"
if [[ -x "$HOME_DIR/runtime/umu/umu-run" ]] && \
   [[ "$("$HOME_DIR/runtime/umu/umu-run" --version 2>&1)" == *"$UMU_VERSION"* ]]; then
  echo "already installed"
else
  curl -fSL --retry 3 -o "$TMP/umu.tar" \
    "https://github.com/Open-Wine-Components/umu-launcher/releases/download/$UMU_VERSION/umu-launcher-$UMU_VERSION-zipapp.tar"
  echo "$UMU_SHA256  $TMP/umu.tar" | sha256sum -c -
  rm -rf "$HOME_DIR/runtime/umu"
  tar xf "$TMP/umu.tar" -C "$HOME_DIR/runtime"
fi

step "$PROTON_TAG"
if [[ -x "$HOME_DIR/runtime/$PROTON_TAG-x86_64/proton" || -x "$HOME_DIR/runtime/$PROTON_TAG/proton" ]]; then
  echo "already installed"
else
  base="https://github.com/GloriousEggroll/proton-ge-custom/releases/download/$PROTON_TAG"
  name="$PROTON_TAG-x86_64.tar.gz"
  curl -fSL --retry 3 -o "$TMP/$name" "$base/$name" || { name="$PROTON_TAG.tar.gz"; curl -fSL --retry 3 -o "$TMP/$name" "$base/$name"; }
  curl -fsSL -o "$TMP/sum" "$base/${name%.tar.gz}.sha512sum"
  (cd "$TMP" && awk -v f="$name" '{print $1"  "f}' sum | sha512sum -c -)
  tar xzf "$TMP/$name" -C "$HOME_DIR/runtime"
fi

step "launcher"
install -m 0755 "$REPO/petitplanet.sh" "$HOME_DIR/petitplanet.sh"
cat > "$HOME_DIR/petitplanet.env" <<EOF
# Written by setup.sh — edit freely.
PETIT_GAME_DIR="$GAME_DIR"
PETIT_PROTON="\$PETIT_HOME/runtime/$(basename "$(latest "$HOME_DIR"/runtime/*"$PROTON_TAG"*)")"
EOF
[[ -n "$INSTALLER" ]] && cp -f "$INSTALLER" "$HOME_DIR/installer/HoYoPlay_install.exe"

if [[ $DO_INSTALL -eq 1 ]]; then
  step "HoYoPlay (first run downloads the Steam Linux Runtime, ~300 MB)"
  "$HOME_DIR/petitplanet.sh" install
fi

if [[ $DESKTOP -eq 1 ]]; then
  step "app launcher entry"
  apps="${XDG_DATA_HOME:-$HOME/.local/share}/applications"
  icons="${XDG_DATA_HOME:-$HOME/.local/share}/icons/hicolor/256x256/apps"
  mkdir -p "$apps" "$icons"
  ico="$(latest "$HOME_DIR"/prefix/drive_c/Program\ Files/HoYoPlay/*/ico/hyg_global.ico)"
  if [[ -n "$ico" ]] && command -v magick >/dev/null; then
    magick "${ico}[0]" -resize 256x256 "$icons/petitplanet.png" 2>/dev/null || true
  fi
  sed "s|@LAUNCHER@|$HOME_DIR/petitplanet.sh|g" "$REPO/applications/petitplanet.desktop" > "$apps/petitplanet.desktop"
  command -v update-desktop-database >/dev/null && update-desktop-database "$apps" 2>/dev/null || true
  echo "$apps/petitplanet.desktop"
fi

step "done"
cat <<EOF
Environment : $HOME_DIR
Game data   : $GAME_DIR
Start       : $HOME_DIR/petitplanet.sh   (or "Petit Planet" in the app launcher)

Hyprland users: add the window rules from hypr/petitplanet.lua (see README).
EOF

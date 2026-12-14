#!/usr/bin/env bash
# Build or update a self-contained Proton environment for Petit Planet (星布谷地).
#
#   ./setup.sh --installer ~/Downloads/PetitPlanet_install_xxx.exe \
#              [--home ~/Games/PetitPlanet] [--game-dir <dir>] \
#              [--proton <tag>] [--no-desktop] [--no-install] [--allow-root]
#   ./setup.sh --update [--home ~/Games/PetitPlanet] [--proton <tag>]
set -euo pipefail

# Print the highest-versioned existing path among the arguments (glob results).
latest() { local p; for p in "$@"; do if [[ -e $p ]]; then printf '%s\n' "$p"; fi; done | sort -V | tail -n1; }

# Pinned versions — bump deliberately, never "latest".
UMU_VERSION="1.4.4"
UMU_SHA256="eb590691841f7fad3fc3ad8fd5db4ccb87849fe7948e62b28ece7a4ee48cc851"
PROTON_TAG="GE-Proton11-16"   # sha512 is verified against the release's .sha512sum

SELF="$(readlink -f "$0")"
REPO="${SELF%/*}"
HOME_DIR="$HOME/Games/PetitPlanet"
GAME_DIR=""
INSTALLER=""
DESKTOP=1
DO_INSTALL=1
UPDATE_ONLY=0
ALLOW_ROOT="${PETIT_ALLOW_ROOT:-0}"

usage() { sed -n '2,7p' "$0" | sed 's/^# \{0,1\}//'; exit "${1:-0}"; }
need_arg() { [[ $# -ge 2 && -n "$2" ]] || { echo "setup.sh: missing value for $1" >&2; usage 2; }; }
while [[ $# -gt 0 ]]; do
  case "$1" in
    --installer)  need_arg "$@"; [[ -f "$2" ]] || { echo "installer not found: $2" >&2; exit 2; }
                  INSTALLER="$(readlink -f "$2")"; shift 2 ;;
    --home)       need_arg "$@"; HOME_DIR="$2"; shift 2 ;;
    --game-dir)   need_arg "$@"; GAME_DIR="$2"; shift 2 ;;
    --proton)     need_arg "$@"; PROTON_TAG="$2"; shift 2 ;;
    --update)     UPDATE_ONLY=1; DO_INSTALL=0; shift ;;
    --no-desktop) DESKTOP=0; shift ;;
    --no-install) DO_INSTALL=0; shift ;;
    --allow-root) ALLOW_ROOT=1; shift ;;
    -h|--help)    usage 0 ;;
    *) echo "unknown option: $1" >&2; usage 2 ;;
  esac
done

if [[ $EUID -eq 0 ]]; then
  if [[ "$ALLOW_ROOT" != 1 ]]; then
    cat >&2 <<EOF
setup.sh: running as root (HOME=$HOME) will install into $HOME_DIR instead of your user directory,
and Wine/Proton and desktop entries are meant to run as a regular user.

Re-run without sudo. If a custom --game-dir failed with Permission denied, make that directory
writable by your user first (or omit --game-dir to keep everything under ~/Games/PetitPlanet).

If you intentionally want to run as root, pass --allow-root (or set PETIT_ALLOW_ROOT=1).
EOF
    exit 1
  fi
  echo "setup.sh: warning: continuing as root (--allow-root); installing to $HOME_DIR" >&2
fi

if [[ $UPDATE_ONLY -eq 1 && ! -f "$HOME_DIR/petitplanet.sh" && ! -f "$HOME_DIR/petitplanet.env" ]]; then
  echo "setup.sh: no existing installation found in $HOME_DIR (omit --update for first-time setup)" >&2
  exit 1
fi

if ! mkdir -p "$HOME_DIR" 2>/dev/null || [[ ! -w "$HOME_DIR" ]]; then
  cat >&2 <<EOF
setup.sh: cannot create or write to --home: $HOME_DIR
Do not run setup.sh with sudo. If this path is on a mounted drive owned by root, grant your user
ownership first (make sure the drive is mounted), then re-run as your regular user:
  sudo mkdir -p "$HOME_DIR" && sudo chown "$USER:$USER" "$HOME_DIR"
EOF
  exit 1
fi
HOME_DIR="$(cd "$HOME_DIR" && pwd)"

# Preserve existing PETIT_GAME_DIR (and PETIT_ALLOW_ROOT) on re-runs / --update unless overridden.
if [[ -f "$HOME_DIR/petitplanet.env" ]]; then
  _existing_game_dir=""
  _existing_allow_root=""
  eval "$(
    export PETIT_HOME="$HOME_DIR"
    # shellcheck source=/dev/null
    source "$HOME_DIR/petitplanet.env"
    printf '_existing_game_dir=%q\n_existing_allow_root=%q\n' \
      "${PETIT_GAME_DIR:-}" "${PETIT_ALLOW_ROOT:-}"
  )"
  [[ -z "$GAME_DIR" && -n "$_existing_game_dir" ]] && GAME_DIR="$_existing_game_dir"
  [[ "$ALLOW_ROOT" != 1 && "$_existing_allow_root" == 1 ]] && ALLOW_ROOT=1
fi
GAME_DIR="${GAME_DIR:-$HOME_DIR/games}"

step() { printf '\n\033[1;36m==> %s\033[0m\n' "$*"; }
need() { command -v "$1" >/dev/null || { echo "missing dependency: $1 ($2)" >&2; exit 1; }; }
need curl curl; need tar tar; need python3 python

HYP_LAUNCHER="$HOME_DIR/prefix/drive_c/Program Files/HoYoPlay/launcher.exe"
if [[ $DO_INSTALL -eq 1 && -z "$INSTALLER" && -f "$HYP_LAUNCHER" ]]; then
  DO_INSTALL=0
fi
[[ $DO_INSTALL -eq 0 ]] || need 7z 7zip
[[ -n "$INSTALLER" || -f "$HOME_DIR/installer/HoYoPlay_install.exe" || $DO_INSTALL -eq 0 ]] \
  || { echo "--installer is required on first setup" >&2; exit 2; }

mkdir -p "$HOME_DIR"/{runtime,logs,installer}
if ! mkdir -p "$GAME_DIR" 2>/dev/null || [[ ! -w "$GAME_DIR" ]]; then
  cat >&2 <<EOF
setup.sh: cannot create or write to --game-dir: $GAME_DIR
Do not run setup.sh with sudo. Omit --game-dir to use $HOME_DIR/games, or if this path is on a
mounted drive owned by root, grant your user ownership first (make sure the drive is mounted):
  sudo mkdir -p "$GAME_DIR" && sudo chown "$USER:$USER" "$GAME_DIR"
EOF
  exit 1
fi
GAME_DIR="$(cd "$GAME_DIR" && pwd)"

umu_ok=0
if [[ -x "$HOME_DIR/runtime/umu/umu-run" ]]; then
  if [[ -f "$HOME_DIR/runtime/umu/.version" && "$(<"$HOME_DIR/runtime/umu/.version")" == "$UMU_VERSION" ]]; then
    umu_ok=1
  elif [[ "$("$HOME_DIR/runtime/umu/umu-run" --version 2>&1)" == *"$UMU_VERSION"* ]]; then
    printf '%s\n' "$UMU_VERSION" > "$HOME_DIR/runtime/umu/.version"
    umu_ok=1
  fi
fi

proton_ok=0
if [[ -x "$HOME_DIR/runtime/$PROTON_TAG-x86_64/proton" || -x "$HOME_DIR/runtime/$PROTON_TAG/proton" ]]; then
  proton_ok=1
fi

TMP=""
umu_pid=""
cleanup() {
  local rc=$?
  [[ -n "$umu_pid" ]] && kill "$umu_pid" 2>/dev/null || true
  [[ -n "$TMP" ]] && rm -rf "$TMP"
  return "$rc"
}
trap cleanup EXIT
if [[ $umu_ok -eq 0 || $proton_ok -eq 0 ]]; then
  TMP="$(mktemp -d)"
fi

if [[ $umu_ok -eq 0 && $proton_ok -eq 0 ]]; then
  # Overlap the small umu download with the large GE-Proton download.
  curl -fsSL --retry 3 --connect-timeout 15 -o "$TMP/umu.tar" \
    "https://github.com/Open-Wine-Components/umu-launcher/releases/download/$UMU_VERSION/umu-launcher-$UMU_VERSION-zipapp.tar" &
  umu_pid=$!
fi

step "$PROTON_TAG"
if [[ $proton_ok -eq 1 ]]; then
  echo "already installed"
else
  base="https://github.com/GloriousEggroll/proton-ge-custom/releases/download/$PROTON_TAG"
  if curl -fsSL --retry 3 --connect-timeout 15 -o "$TMP/sum" "$base/$PROTON_TAG-x86_64.sha512sum"; then
    name="$PROTON_TAG-x86_64.tar.gz"
  else
    curl -fsSL --retry 3 --connect-timeout 15 -o "$TMP/sum" "$base/$PROTON_TAG.sha512sum"
    name="$PROTON_TAG.tar.gz"
  fi
  curl -fSL --retry 3 --connect-timeout 15 -o "$TMP/$name" "$base/$name"
  (cd "$TMP" && awk -v f="$name" '{print $1"  "f}' sum | sha512sum -c -)
  if command -v pigz >/dev/null; then
    tar -I pigz -xf "$TMP/$name" -C "$HOME_DIR/runtime"
  else
    tar xzf "$TMP/$name" -C "$HOME_DIR/runtime"
  fi
fi

step "umu-launcher $UMU_VERSION"
if [[ $umu_ok -eq 1 ]]; then
  echo "already installed"
else
  if [[ -n "$umu_pid" ]]; then
    wait "$umu_pid"
    umu_pid=""
  else
    curl -fSL --retry 3 --connect-timeout 15 -o "$TMP/umu.tar" \
      "https://github.com/Open-Wine-Components/umu-launcher/releases/download/$UMU_VERSION/umu-launcher-$UMU_VERSION-zipapp.tar"
  fi
  echo "$UMU_SHA256  $TMP/umu.tar" | sha256sum -c -
  rm -rf "$HOME_DIR/runtime/umu"
  tar xf "$TMP/umu.tar" -C "$HOME_DIR/runtime"
  printf '%s\n' "$UMU_VERSION" > "$HOME_DIR/runtime/umu/.version"
fi

step "launcher"
install -m 0755 "$REPO/petitplanet.sh" "$HOME_DIR/petitplanet.sh"
proton_dir="$(latest "$HOME_DIR/runtime/$PROTON_TAG" "$HOME_DIR/runtime/$PROTON_TAG"-*)"
env_quote() {
  if [[ "$1" =~ ^[A-Za-z0-9_./:-]+$ ]]; then printf '"%s"' "$1"; else printf '%q' "$1"; fi
}
set_env_var() {
  local file="$1" key="$2" val="$3" line found=0 out=""
  if [[ -f "$file" ]]; then
    while IFS= read -r line || [[ -n "$line" ]]; do
      if [[ "$line" == "$key="* || "$line" == "export $key="* ]]; then
        out+="${key}=${val}"$'\n'
        found=1
      else
        out+="${line}"$'\n'
      fi
    done < "$file"
  fi
  if [[ $found -eq 0 ]]; then
    out+="${key}=${val}"$'\n'
  fi
  printf '%s' "$out" > "$file"
}
env_file="$HOME_DIR/petitplanet.env"
[[ -f "$env_file" ]] || printf '# Written by setup.sh — edit freely.\n' > "$env_file"
set_env_var "$env_file" PETIT_GAME_DIR "$(env_quote "$GAME_DIR")"
set_env_var "$env_file" PETIT_PROTON "\"\$PETIT_HOME/runtime/${proton_dir##*/}\""
set_env_var "$env_file" PETIT_REPO "$(env_quote "$REPO")"
if [[ "$ALLOW_ROOT" == 1 ]]; then
  set_env_var "$env_file" PETIT_ALLOW_ROOT 1
fi
[[ -n "$INSTALLER" ]] && cp -f "$INSTALLER" "$HOME_DIR/installer/HoYoPlay_install.exe"

if [[ $DO_INSTALL -eq 1 ]]; then
  step "HoYoPlay (first run downloads the Steam Linux Runtime, ~300 MB)"
  PETIT_ALLOW_ROOT="$ALLOW_ROOT" "$HOME_DIR/petitplanet.sh" install
fi

if [[ $DESKTOP -eq 1 ]]; then
  step "app launcher entry"
  apps="${XDG_DATA_HOME:-$HOME/.local/share}/applications"
  icons="${XDG_DATA_HOME:-$HOME/.local/share}/icons/hicolor/256x256/apps"
  mkdir -p "$apps" "$icons"
  ico="$(latest "$HOME_DIR"/prefix/drive_c/Program\ Files/HoYoPlay/*/ico/hyg_global.ico)"
  if [[ -n "$ico" && ( ! -f "$icons/petitplanet.png" || "$ico" -nt "$icons/petitplanet.png" ) ]] && command -v magick >/dev/null; then
    magick "${ico}[0]" -resize 256x256 "$icons/petitplanet.png" 2>/dev/null || true
  fi
  desktop_tpl="$(<"$REPO/applications/petitplanet.desktop")"
  desktop_out="${desktop_tpl//@LAUNCHER@/$HOME_DIR/petitplanet.sh}"
  desktop_file="$apps/petitplanet.desktop"
  if [[ ! -f "$desktop_file" || "$(<"$desktop_file")" != "$desktop_out" ]]; then
    printf '%s\n' "$desktop_out" > "$desktop_file"
    command -v update-desktop-database >/dev/null && update-desktop-database "$apps" 2>/dev/null || true
  fi
  echo "$desktop_file"
fi

if [[ $UPDATE_ONLY -eq 1 ]]; then
  hypr_user="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/petitplanet.lua"
  if [[ -f "$hypr_user" ]] && command -v diff >/dev/null && \
     ! diff -q <(grep -v '^local scale =' "$hypr_user") <(grep -v '^local scale =' "$REPO/hypr/petitplanet.lua") >/dev/null 2>&1; then
    echo "note: hypr/petitplanet.lua in the repo differs from $hypr_user (update manually to keep your scale setting)"
  fi
fi

step "done"
cat <<EOF
Environment : $HOME_DIR
Game data   : $GAME_DIR
Start       : $HOME_DIR/petitplanet.sh   (or "Petit Planet" in the app launcher)
Update      : $HOME_DIR/petitplanet.sh update
Steam Input : add "$HOME_DIR/petitplanet.sh" as a non-Steam game named "Petit Planet" (leave compatibility off)

Hyprland users: add the window rules from hypr/petitplanet.lua (see README).
EOF

[简体中文](README.md) · [繁體中文](README.zh-TW.md) · **English** · [日本語](README.ja.md)

# Petit Planet (星布谷地) on Linux with Proton

> [!NOTE]
> This is for **Linux** and doesn't use Steam. On Windows, just use the official installer.
> This project is not made by miHoYo and contains no game files.
> It was tested on Hyprland (Wayland) with an NVIDIA GPU. Other desktops (GNOME, KDE, …) and AMD/Intel GPUs are untested; `hypr/petitplanet.lua` only applies to Hyprland.

Run miHoYo's HoYoPlay launcher and Petit Planet outside Steam with umu-launcher and GE-Proton.

- Proton, umu and the Wine prefix all live in one folder (`~/Games/PetitPlanet` by default). Steam isn't needed, and the prefix isn't shared with other games.
- umu and GE-Proton are pinned and checksum-verified, so system or Steam updates don't change them.
- The game can go on another drive: HoYoPlay's default install path is linked to a directory you choose.
- HoYoPlay updates the launcher and the game itself, as on Windows.
- It runs on native Wayland (winewayland) by default, which avoids the NVIDIA + XWayland freeze after cutscenes and lets input methods (fcitx5) type Chinese or Japanese.

> Status: HoYoPlay, game download, the game itself, cutscenes and CJK input are confirmed on real hardware. See [Test status](#test-status) and [Known limitations](#known-limitations).

## Layout

```
~/Games/PetitPlanet/              ← PETIT_HOME (created by setup.sh)
├── petitplanet.sh                ← launcher (copied from this repo)
├── petitplanet.env               ← paths (game dir, Proton version)
├── installer/HoYoPlay_install.exe
├── runtime/
│   ├── umu/umu-run               ← umu-launcher zipapp (pinned)
│   └── GE-Proton11-16-x86_64/    ← GE-Proton (pinned)
├── prefix/                       ← dedicated Wine prefix (drive_c is here)
│   └── drive_c/Program Files/HoYoPlay/
│       └── games → /mnt/data/Games/PetitPlanet   ← link to the game drive
└── logs/                         ← Proton logs

/mnt/data/Games/PetitPlanet/      ← PETIT_GAME_DIR (game data, tens of GB)
```

The only thing outside is the Steam Linux Runtime container that umu downloads (`~/.local/share/umu/steamrt4`, about 300 MB), shared by all umu games.

### Repository contents

| File | Purpose |
|---|---|
| `setup.sh` | builds the whole environment in one go |
| `petitplanet.sh` | the launcher (setup.sh copies it into the environment) |
| `hypr/petitplanet.lua` | Hyprland window rules |
| `applications/petitplanet.desktop` | app launcher entry template |
| `tools/freeze-recorder.sh` | diagnostics: records window and GPU state around a freeze |

## Requirements

| Item | Notes |
|---|---|
| System | x86_64 Linux with a Vulkan driver (NVIDIA proprietary or Mesa) |
| Packages | `curl`, `tar`, `7z` (`7zip` or `p7zip`), `python3`; optional: `imagemagick` (menu icon) |
| Disk | about 1.5 GB for the environment, plus the game (reserve 50 GB or more) |
| Installer | `PetitPlanet_install_*.exe` from the official website |
| CJK input (optional) | a Wayland compositor with `text-input-v3`, plus fcitx5 or ibus |

Arch / Omarchy:

```bash
sudo pacman -S --needed curl tar 7zip python imagemagick
```

## Installation

### 1. Get the repo and the official installer

```bash
git clone https://github.com/TW527E/petitplanet-linux-proton.git ~/Projects/petitplanet-linux-proton
cd ~/Projects/petitplanet-linux-proton
```

Download the Windows installer from the Petit Planet website (named like `PetitPlanet_install_ua_xxxxxxxx.exe`).

### 2. Run setup.sh

```bash
./setup.sh --installer ~/Downloads/PetitPlanet_install_ua_xxxxxxxx.exe \
           --game-dir /mnt/data/Games/PetitPlanet
```

| Option | Default | Purpose |
|---|---|---|
| `--installer` | (required the first time) | path to the official installer |
| `--home` | `~/Games/PetitPlanet` | where the environment goes |
| `--game-dir` | `<home>/games` | where the game goes (can be another drive) |
| `--proton` | `GE-Proton11-16` | use another GE-Proton release |
| `--no-desktop` | | skip the app launcher entry |
| `--no-install` | | prepare the runtime only, don't install HoYoPlay |

It will:

1. Download the umu-launcher zipapp and verify its sha256.
2. Download GE-Proton and verify it against the official `.sha512sum`.
3. Copy `petitplanet.sh` into the environment and write `petitplanet.env`.
4. Create the prefix and unpack the installer from Linux into `C:\Program Files\HoYoPlay` (see [Why not run the official installer?](#why-not-run-the-official-installer)).
5. Link HoYoPlay's `games` folder to `--game-dir`.
6. Create the "Petit Planet" app launcher entry and icon.

On the first run umu downloads the Steam Linux Runtime, which takes a few minutes.

### 3. (Hyprland) Add the window rules

```bash
cp hypr/petitplanet.lua ~/.config/hypr/petitplanet.lua
echo 'require("hypr.petitplanet")' >> ~/.config/hypr/hyprland.lua
hyprctl reload && hyprctl configerrors
```

The rules do two things:

- Float and center HoYoPlay. HoYoPlay is a fixed-size CEF window. When tiled it only paints the top part and leaves the rest black.
- Pin the main window to its content size. Under native Wayland the window is created 30 px taller than its content (a caption HoYoPlay never draws), leaving a black strip at the bottom.

**Edit `scale` at the top of the file first**: set it to the scale of the monitor HoYoPlay opens on (`scale` in `hyprctl monitors`). HoYoPlay's content is always 1280×720 physical pixels, and the rule converts that to `1280/scale × 720/scale` logical pixels. Use `1` for an unscaled monitor.

> The rules use Hyprland's Lua config format (what Omarchy uses now). With an older `hyprland.conf`, the equivalent is roughly
> `windowrule = float, center, class:^(hyp\.exe)$` and `windowrule = size 1024 576, class:^(hyp\.exe)$, title:^(HoYoPlay)$` (syntax varies between versions; check the Hyprland wiki).

### 4. Start HoYoPlay and download the game

```bash
~/Games/PetitPlanet/petitplanet.sh
```

Or pick "Petit Planet" in the app launcher.

1. Click **Get Game** and read and accept the terms yourself.
2. **Keep the default install path** (`C:\Program Files\HoYoPlay\games\Petit Planet Game`). It is already linked to `--game-dir`, and the free-space check shows that drive's capacity.
3. Click **Start Installation** and wait for the download.

> Don't pick another drive in Wine's file chooser. That dialog wants a *file* and can't select an empty folder, and going around the link would put the game back on C:.

### 5. Play

When the download finishes, click **Start Game** in HoYoPlay.

The logs will show the anti-cheat kernel driver failing (`initDriver Failed` and similar). Wine can't load Windows kernel drivers; this is expected and the game still runs.

## Daily use

```bash
P=~/Games/PetitPlanet/petitplanet.sh
$P                 # start HoYoPlay
$P info            # show paths, versions and Wayland mode
$P kill            # kill everything in this prefix (when stuck)
$P run some.exe    # run another exe in the same prefix
$P tricks vcrun2022  # install a winetricks component into this prefix
$P install         # reinstall / repair HoYoPlay (keeps the downloaded game)
$P trace           # start HoYoPlay with Wine focus and window event logging
```

### Environment variables

| Variable | Default | Purpose |
|---|---|---|
| `PETIT_WAYLAND` | `1` | `0` falls back to XWayland |
| `WAYLANDDRV_IME` | `1` (under native Wayland) | `0` turns off input method integration |
| `PETIT_GAME_DIR` | from `petitplanet.env` | game directory |
| `PETIT_PROTON` | from `petitplanet.env` | which Proton to use |

For debugging, add `UMU_LOG=debug` or `PROTON_LOG=1`; logs go to `~/Games/PetitPlanet/logs/`.

## Design notes

### Why umu-launcher?

[umu-launcher](https://github.com/Open-Wine-Components/umu-launcher) runs Proton inside the Steam Linux Runtime container (pressure-vessel), so the environment is nearly identical to running under Steam, but Steam doesn't need to be open and we choose the prefix and Proton version ourselves. That is more stable than system Wine (which changes with every rolling update) and cleaner than adding the game to Steam as a non-Steam game (nothing mixes into Steam's compatdata).

### Why GE-Proton, and why pinned?

GE-Proton carries extra game fixes and media codecs, and umu expects it (`umu-run winetricks` needs GE-Proton or UMU-Proton). Pinning keeps a working combination from changing on its own. To upgrade, pass a new version with `--proton`; the old one stays in `runtime/` and you can switch back via `PETIT_PROTON` in `petitplanet.env`.

### Why not run the official installer?

Under Wine the official installer fails with "Failed to unzip file. Please try again." Investigation showed:

- The installer extracts its bundled `app.7z` and `7z.exe` to `%TEMP%`, then calls 7z to unpack.
- Running that same `7z.exe` on that same file by hand in the same prefix works, and the archive is intact.
- So what fails is the installer's own wrapper logic, not the data or the unpacker.

The installer is itself a 7z container (`7z l PetitPlanet_install_*.exe` lists its contents), so `petitplanet.sh install` unpacks it from Linux into the place it would have gone, `C:\Program Files\HoYoPlay`, and adds:

- `launcher.exe` in the root (copied from the version folder, matching an official install).
- The registry value `HKLM\...\Uninstall\HYP_1_0_global\InstallPath`, which HoYoPlay uses to find itself.

The result is identical to an official install and keeps updating itself through `HYUpdater`.

### Why a link to put the game on another drive?

HoYoPlay's "choose install path" opens Wine's file dialog, which wants a file and can't select an empty folder. So the default path itself is put on the target drive:

```
C:\Program Files\HoYoPlay\games  →  /mnt/data/Games/PetitPlanet
```

Wine follows the link, so the free-space check reports the target drive. `petitplanet.sh` also adds the directory to `PRESSURE_VESSEL_FILESYSTEMS_RW` so the container can always read and write it, and checks the link on every start, recreating it if it's gone.

> Use a native Linux filesystem (ext4, btrfs, xfs) for the game drive. NTFS/exFAT have case and permission problems that often break Proton games.
> A hard disk works, but loading and scene changes will be slower than on an SSD.

### Why native Wayland by default?

Under XWayland (Proton's default) the game often froze after a cutscene and only recovered after switching to another workspace and back. Recording the state around the freeze with `tools/freeze-recorder.sh` showed:

- The game process was still running, but GPU usage dropped to 0% and the screen stayed on the last frame.
- The window had no focus or state changes during that time, so the game had not paused itself after losing focus.
- Switching workspaces hides and re-shows the window; XWayland rebuilds its presentation path and the picture comes back.

So the stall is in the DXVK swapchain presenting through XWayland. The test machine uses the NVIDIA driver. With winewayland (`PROTON_ENABLE_WAYLAND=1`), Wine hands frames straight to the Wayland compositor without XWayland, and the freeze has not come back.

Proton stays on XWayland by default because winewayland is still new: some features are opt-in (input methods, for example), and window behaviour of some games and launchers doesn't fully match yet. Most games don't have this problem under XWayland, so XWayland is the safer default. This game happens to hit the NVIDIA + XWayland issue, so here the default is flipped; `PETIT_WAYLAND=0` switches back.

How the two modes compare in practice:

| | Native Wayland (default) | XWayland (`PETIT_WAYLAND=0`) |
|---|---|---|
| Freeze after cutscenes | hasn't happened again | frequent, recovers after switching workspaces |
| CJK input | fcitx5/ibus work directly (`WAYLANDDRV_IME=1`) | needs XIM set up separately (untested) |
| IME candidate window | hidden in fullscreen, top-left in windowed mode | untested |
| Black strip under HoYoPlay | yes, fixed by the step 3 rule | no |
| Black frame on announcement popup | not checked | yes |

Native Wayland has two side effects, both handled here:

- Input methods: winewayland's IME support (`zwp_text_input_v3`) is off by default. The launcher sets `WAYLANDDRV_IME=1`, so fcitx5 / ibus can type CJK text in game.
- Black strip under HoYoPlay: the window is 30 px taller than its content, fixed by the size rule in [step 3](#3-hyprland-add-the-window-rules).

## Known limitations

### Input method candidate window

CJK input works, but the candidate window is not visible in fullscreen, and in windowed mode it always appears at the top-left corner of the game window. This project can't fix either one:

- Not visible in fullscreen: under native Wayland the candidate window is a fcitx5 popup that the compositor draws over the game. Hyprland doesn't draw input method popups over fullscreen windows ([Hyprland #5399](https://github.com/hyprwm/Hyprland/issues/5399)). Making the window "maximized while the game thinks it is fullscreen" makes the candidates appear, but crops part of the game picture, so it isn't worth it.
- Stuck at the top-left: logging a typing session with `PROTON_LOG=+imm` shows the game never calls `ImmSetCompositionWindow` / `ImmSetCandidateWindow` to say where its text box is. Wine has no position to pass to the input method, so the candidates go to the window origin.

In practice: type as usual in fullscreen and pick candidates with Space or the number keys; switch to windowed mode temporarily when you need to see the candidate list.

## Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| Installer says "Failed to unzip file" | The official installer's unpack step fails under Wine | Use `petitplanet.sh install` (setup.sh already does) |
| HoYoPlay paints only the top part, the rest is black | The window is tiled | Add the float rule from step 3 and restart HoYoPlay (rules only apply to new windows) |
| A black strip at the bottom of HoYoPlay | Under native Wayland the window is 30 px taller than its content | Add the step 3 rules and make sure `scale` matches the monitor |
| Screen freezes after a cutscene until you switch workspaces | The game is running on XWayland | Check that `petitplanet.sh info` shows `Wayland native`; if it says XWayland, check for `PETIT_WAYLAND=0` or that you launched outside a Wayland session |
| No candidate window, or candidates at the top-left | Hyprland doesn't draw IME popups over fullscreen windows; the game never reports its text box position | Can't be fixed here, see [Known limitations](#known-limitations) |
| Can't type CJK text in game | IME integration is off, or the input method isn't running | Check that `info` shows `IME=1` and that fcitx5/ibus is running; under XWayland set up XIM separately |
| Black frame around the announcement popup (bottom right) | Wine has no per-pixel transparency in XWayland mode | Cosmetic only; click ✕ to close it |
| Can't choose another drive as install path | Wine's file dialog can't select an empty folder | Keep the default path, see [Why a link](#why-a-link-to-put-the-game-on-another-drive) |
| `petitplanet: warning: …games is a real directory` | The game was already installed to C: with the default path | Move the contents of `…/HoYoPlay/games` to `PETIT_GAME_DIR`, delete the empty `games` folder, and start again; the link is created automatically |
| No response for a long time on first start | umu is downloading the Steam Linux Runtime | Wait for it; watch `logs/` or the terminal |
| Processes stuck, can't restart | Wine processes didn't exit | `petitplanet.sh kill` |

### Reporting a freeze

```bash
tools/freeze-recorder.sh          # leave it running, reproduce, then Ctrl+C
```

It logs Hyprland events and, once a second, the game window's state, the game's CPU usage and GPU usage (NVIDIA, via `nvidia-smi`) to `~/Games/PetitPlanet/logs/freeze-*.log`. It needs `socat` and `jq`. For Wine-side focus events, start with `petitplanet.sh trace`.

## Test status

Tested on: Arch Linux (Omarchy), Hyprland 0.57 (Wayland), RTX 3070 (NVIDIA 620.73), 2560×1440 at scale 1.25, GE-Proton11-16, umu-launcher 1.4.4, HoYoPlay 1.20.1.392, fcitx5.

| Item | Status |
|---|---|
| HoYoPlay install | ✅ (unpacked from Linux) |
| HoYoPlay UI, announcements, network | ✅ |
| Game download to another drive | ✅ |
| Game start, login, gameplay | ✅ |
| No freeze after cutscenes | ✅ (native Wayland) |
| In-game Chinese input (fcitx5) | ✅ |
| Input method candidate window | ⚠️ hidden in fullscreen; top-left in windowed mode (see [Known limitations](#known-limitations)) |
| No black strip in HoYoPlay | ✅ (Hyprland size rule) |

## Uninstall

```bash
~/Games/PetitPlanet/petitplanet.sh kill
rm -rf ~/Games/PetitPlanet                 # environment
rm -rf /mnt/data/Games/PetitPlanet         # game data (check the path!)
rm -f ~/.local/share/applications/petitplanet.desktop \
      ~/.local/share/icons/hicolor/256x256/apps/petitplanet.png
# Hyprland: delete ~/.config/hypr/petitplanet.lua and the require line in hyprland.lua
```

`~/.local/share/umu` is shared by all umu games; delete it only if you have no other umu games.

## Disclaimer

This project is not affiliated with miHoYo / HoYoverse / COGNOSPHERE. It only provides setup scripts for running the official Windows client on Linux and contains or modifies no game files. Playing on an unsupported platform is at your own risk regarding your account.

## License

The scripts and docs in this repo are released under the [MIT](LICENSE) license. No third-party code is included.

None of the following is in the repo. `setup.sh` downloads them from their official sources, or you provide them, and each keeps its own license:

- [umu-launcher](https://github.com/Open-Wine-Components/umu-launcher) (GPL-3.0)
- [GE-Proton](https://github.com/GloriousEggroll/proton-ge-custom) (each component under its own license)
- Steam Linux Runtime (downloaded by umu)
- HoYoPlay and the Petit Planet game (proprietary software by miHoYo)

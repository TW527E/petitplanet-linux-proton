[简体中文](README.md) · [繁體中文](README.zh-TW.md) · **English** · [日本語](README.ja.md)

# Playing Petit Planet (星布谷地) on Linux with Proton

> [!NOTE]
> - **Linux only**. Steam is optional; see [Using a controller with Steam Input](#using-a-controller-with-steam-input). On Windows, install the official client directly.
> - Not affiliated with miHoYo; no game files are included in this repo.
> - Tested only on **Arch Linux (Omarchy) + Hyprland (Wayland) + NVIDIA RTX 3070**. GNOME/KDE and AMD/Intel GPUs are untested; `hypr/petitplanet.lua` is for Hyprland only.

Run HoYoPlay and Petit Planet on their own or from your Steam library using **umu-launcher + a pinned GE-Proton**. Both the runtime environment and the game live under `~/Games/PetitPlanet` by default, with native Wayland enabled (to avoid NVIDIA + XWayland cutscene freezes) and fcitx5 CJK input support.

## Quick start

<details>
<summary>Want an AI agent to do it? Paste this prompt into Claude Code, Codex, or similar</summary>

The agent needs to be able to run commands on your machine. Download the official installer from the website yourself first; the agent handles the rest:

```text
Following the README at https://github.com/TW527E/petitplanet-linux-proton, install the Proton environment for Petit Planet (星布谷地) on this Linux machine.

1. Read the whole README first. Check that the system is x86_64 with a Vulkan driver, and that there is at least 1.5 GB free for the home directory and 50 GB for the game directory.
2. Install the dependencies listed in the README. List any command that needs sudo and wait for my approval before running it.
3. Clone the repo to ~/Projects/petitplanet-linux-proton.
4. Look for PetitPlanet_install_*.exe in ~/Downloads. If it isn't there, stop and ask me. Do not download it from any other source.
5. Ask me whether the game should go on another drive (--game-dir), then run setup.sh as my regular user. Never run setup.sh with sudo.
6. If I use Hyprland, add the window rules from step 3 of the README, set scale from hyprctl monitors, then run hyprctl reload && hyprctl configerrors.
7. Run ~/Games/PetitPlanet/petitplanet.sh info to check the setup. Finally, tell me which commands you ran, which ones used sudo, and what I need to click next in HoYoPlay.
```

</details>

### 1. Dependencies, installer, and repo

Requires x86_64 Linux with a Vulkan driver, ~1.5 GB for the environment, and 50 GB+ for the game. Optional: `pigz` for faster extraction, `imagemagick` for the menu icon.

```bash
# Arch / Omarchy
sudo pacman -S --needed curl tar 7zip python imagemagick pigz
```

Download the official Windows installer (`PetitPlanet_install_ua_xxxxxxxx.exe`) from the Petit Planet website into `~/Downloads`, then clone this repo:

```bash
git clone https://github.com/TW527E/petitplanet-linux-proton.git ~/Projects/petitplanet-linux-proton
cd ~/Projects/petitplanet-linux-proton
```

### 2. Run `setup.sh`

Run **as your regular user** (**do not use `sudo`**—running as root sets `HOME=/root` and installs into `/root/Games/PetitPlanet`; the script warns and stops unless `--allow-root` is explicitly passed):

```bash
./setup.sh --installer ~/Downloads/PetitPlanet_install_ua_xxxxxxxx.exe
```

Everything is installed together under `~/Games/PetitPlanet` by default. On the first run, umu downloads ~300 MB for the Steam Linux Runtime, so waiting a few minutes is normal.

<details>
<summary>Optional: put the game on another drive (<code>--game-dir</code>) or pass other flags</summary>

To keep the tens of GB of game data on another Linux partition (ext4 / btrfs / xfs; avoid NTFS / exFAT), make sure the drive is mounted and writable by your user. If the mount point is owned by root, grant yourself ownership first and then run `setup.sh` **without `sudo`**:

```bash
sudo mkdir -p /path/to/your/drive/PetitPlanet
sudo chown "$USER:$USER" /path/to/your/drive/PetitPlanet

./setup.sh --installer ~/Downloads/PetitPlanet_install_ua_xxxxxxxx.exe \
           --game-dir /path/to/your/drive/PetitPlanet
```

Other flags: `--home <dir>` (default `~/Games/PetitPlanet`), `--proton <tag>` (default `GE-Proton11-16`), `--no-desktop`, `--no-install`, `--allow-root`.

</details>

### 3. Add Hyprland window rules (Hyprland only)

HoYoPlay is a fixed 1280×720 CEF window that breaks when tiled and shows an extra 30 px black strip at the bottom under native Wayland. Copy the rule and **edit `scale` at the top of `petitplanet.lua`** to match `hyprctl monitors` (`1` if unscaled):

```bash
cp hypr/petitplanet.lua ~/.config/hypr/petitplanet.lua
echo 'require("hypr.petitplanet")' >> ~/.config/hypr/hyprland.lua
# Edit `scale` in ~/.config/hypr/petitplanet.lua, then reload:
hyprctl reload && hyprctl configerrors
```

For legacy `hyprland.conf`, use roughly `windowrule = float, center, class:^(hyp\.exe|steam_app_[0-9]+)$, title:^(Dialog - )?HoYoPlay$` and `windowrule = size 1024 576, class:^(hyp\.exe|steam_app_[0-9]+)$, title:^(HoYoPlay)$` (adjust size for your monitor scale).

### 4. Launch and download the game

Open "Petit Planet" from your app menu, or run:

```bash
~/Games/PetitPlanet/petitplanet.sh
```

Click **Get Game** and **leave the default install path alone** (`C:\Program Files\HoYoPlay\games\Petit Planet Game`)—it is already symlinked to your game directory (`~/Games/PetitPlanet/games` by default, or your `--game-dir`) and the free-space check reads that drive directly. Once downloaded, click **Start Game**.

> Anti-cheat kernel driver errors like `initDriver Failed` in logs are normal under Wine (same as Genshin) and do not affect gameplay.

## Using a controller with Steam Input

Steam Input maps controller buttons and sticks to keyboard and mouse actions. The Steam shortcut uses the same GE-Proton build, prefix, and game files. HoYoPlay still handles updates.

> [!IMPORTANT]
> - **Launched from Steam, the game runs on XWayland instead of native Wayland.** Steam only applies the shortcut's controller layout while it sees the game window focused, and it can't see native Wayland windows. On native Wayland the controller stays on the desktop layout and does nothing in game. `petitplanet.sh` detects the Steam launch and switches automatically.
> - On some NVIDIA systems this brings back the freeze after cutscenes. Switch workspaces and back to recover. To force native Wayland anyway, set the launch options to `PETIT_WAYLAND=1 %command%`; the controller will then stop working in game.

If you installed an older version, run `~/Games/PetitPlanet/petitplanet.sh update` first to refresh the launcher. On Hyprland, also copy the new window rules from step 3, keeping your own `scale` setting.

1. Quit HoYoPlay completely, including its tray icon, and connect your controller. In Steam, choose **Games → Add a Non-Steam Game to My Library**.
2. Browse to the installed `~/Games/PetitPlanet/petitplanet.sh` and click **Add Selected Programs**. If hidden folders don't show up, type the path directly.
3. Right-click the new shortcut and open **Properties**. Rename it to `Petit Planet` and leave the launch options blank. Don't force a Steam Play compatibility tool; the script already starts Proton. The Steam Overlay is not needed for Steam Input.
4. Under **Controller**, enable Steam Input. In the controller layout, open **Templates** and pick **Keyboard (WASD) and Mouse**, then adjust the buttons. Searching for the game name only lists these built-in templates under the shortcut's name.
5. Click **Play** in Steam, then **Start Game** in HoYoPlay. If Steam still shows the game as running after you quit, exit HoYoPlay from the system tray.

To change the layout later, use the controller icon on the game's library page. It opens a separate window, so it works while the game is running.

## Daily usage & fast updates

```bash
P=~/Games/PetitPlanet/petitplanet.sh
$P                    # launch HoYoPlay
$P update             # pull repo updates and refresh launcher/runtime (keeps game data)
$P info               # show paths, versions, and Wayland/IME mode
$P kill               # kill all processes in this prefix if hung
$P install [exe]      # reinstall / repair HoYoPlay
$P run <exe>          # run another exe in this prefix
$P tricks <verb>      # install a winetricks verb
$P trace              # launch with Wine focus/window event logging
```

- **Fast repo update**: run `~/Games/PetitPlanet/petitplanet.sh update` (or `git pull && ./setup.sh --update` inside the repo). It preserves your existing `PETIT_GAME_DIR` and finishes in under a second when pinned runtimes haven't changed.
- **Inline env overrides**: `PETIT_WAYLAND=0` falls back to XWayland, `WAYLANDDRV_IME=0` disables Wayland IME, `UMU_LOG=debug` / `PROTON_LOG=1` writes logs to `logs/`, and `PETIT_GAME_DIR` / `PETIT_PROTON` override `petitplanet.env`.

## Folder layout

```text
~/Games/PetitPlanet/              ← PETIT_HOME (everything lives here by default)
├── petitplanet.sh                ← launcher
├── petitplanet.env               ← path & version config (edit freely)
├── installer/HoYoPlay_install.exe
├── runtime/
│   ├── umu/umu-run               ← pinned umu-launcher
│   └── GE-Proton11-16-x86_64/    ← pinned GE-Proton
├── prefix/                       ← dedicated Wine prefix
│   └── drive_c/Program Files/HoYoPlay/
│       └── games → ~/Games/PetitPlanet/games
├── games/                        ← PETIT_GAME_DIR (change with --game-dir)
└── logs/                         ← Proton logs
```

The only shared folder outside is `~/.local/share/umu/steamrt4` (~300 MB, Steam Linux Runtime).

## Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| Installer says `Failed to unzip file` | Official installer fails to unpack under Wine | Use `petitplanet.sh install` (`setup.sh` already does) |
| HoYoPlay only renders top half / bottom black strip | Tiled window, or extra 30 px caption under Wayland | Add Step 3 Hyprland rules, match `scale`, restart HoYoPlay |
| Game closes a few seconds after **Start Game**; crash log says `GetGfxDevicePtr() returns nullptr` | The protection module (`mhypbase.dll`) crashes when `umu.exe` launches the game | Update the launcher (`petitplanet.sh update`); it now sets `UMU_USE_STEAM=1` |
| Freezes after cutscenes until switching workspaces | Running on XWayland | Run `petitplanet.sh info` and check for `native` (and no `PETIT_WAYLAND=0`). Launches from Steam use XWayland on purpose; see [Steam Input](#using-a-controller-with-steam-input) |
| Can't type CJK in game | IME off or fcitx5 not running | Check `petitplanet.sh info` shows `IME=1` and fcitx5 is running |
| No IME candidate box, or stuck top-left | Hyprland hides fullscreen IME popups; game omits coordinates | See [Known limitations](#known-limitations) |
| Can't pick another drive in HoYoPlay | Wine file picker can't select empty folders | Leave the default path; set `--game-dir` via `setup.sh` |
| `warning: …games is a real directory` | Game previously installed directly to C: | Move `…/HoYoPlay/games` contents to `PETIT_GAME_DIR`, delete empty folder, restart |
| First launch sits with no window | umu is downloading Steam Linux Runtime | Wait for download; check terminal or `logs/` |
| Hung and won't reopen | Leftover Wine processes | Run `petitplanet.sh kill` |

To debug freezes yourself, run `tools/freeze-recorder.sh` (needs `socat` and `jq`, writes Hyprland events and per-second GPU usage to `logs/freeze-*.log`) or `petitplanet.sh trace`.

## Known limitations

**IME candidate window**: CJK typing works with fcitx5, but the candidate box is hidden in fullscreen (Hyprland doesn't draw IME popups over fullscreen windows, [Hyprland #5399](https://github.com/hyprwm/Hyprland/issues/5399)) and stays pinned to the top-left corner in windowed mode (`PROTON_LOG=+imm` shows the game never calls `ImmSetCompositionWindow` or `ImmSetCandidateWindow`). In practice, blind-type with Space/number keys in fullscreen and toggle windowed mode briefly for rare characters.

## Design notes

- **umu-launcher + pinned GE-Proton**: runs inside Steam Linux Runtime (pressure-vessel) without Steam, isolated from rolling Arch Wine updates and Steam compatdata. Versions are pinned and checksum-verified; upgrade with `setup.sh --proton <tag>` (old builds remain in `runtime/` for quick rollback).
- **Linux-side 7z unpack**: the official `.exe` installer fails under Wine with `Failed to unzip file`, but it is a standard 7z container. Unpacking from Linux into `C:\Program Files\HoYoPlay` and writing `HYP_1_0_global\InstallPath` matches a Windows install and lets `HYUpdater` update normally.
- **Symlink for another drive**: Wine's file picker rejects empty folders, so `C:\Program Files\HoYoPlay\games` is symlinked to `PETIT_GAME_DIR` and exposed via `PRESSURE_VESSEL_FILESYSTEMS_RW`, giving HoYoPlay accurate free-space checks.
- **Native Wayland by default**: on NVIDIA + XWayland, cutscenes repeatedly stalled DXVK's swapchain (GPU dropped to 0% until switching workspaces, then jumped back to 37%). Switching to `PROTON_ENABLE_WAYLAND=1` eliminated the freezes; `WAYLANDDRV_IME=1` enables fcitx5 automatically.

| Item | Native Wayland (default) | XWayland (`PETIT_WAYLAND=0`) |
|---|---|---|
| Freeze after cutscenes | Gone | Almost every cutscene until switching workspaces |
| In-game CJK input | fcitx5 works out of the box (`WAYLANDDRV_IME=1`) | Needs separate XIM setup (untested) |
| Black strip under HoYoPlay | Yes (trimmed by Step 3 rule) | No |

## Tested setup & uninstall

**Tested on**: Arch Linux (Omarchy) · Hyprland 0.57 (Wayland) · RTX 3070 (NVIDIA 620.73) · 2560×1440 (1.25×) · GE-Proton11-16 · umu-launcher 1.4.4 · HoYoPlay 1.20.1.392 · fcitx5.

**Uninstall** (double-check paths before deleting):

```bash
~/Games/PetitPlanet/petitplanet.sh kill
rm -rf ~/Games/PetitPlanet                  # environment & default game dir
# If you passed a separate --game-dir during setup, delete that directory too
rm -f ~/.local/share/applications/petitplanet.desktop \
      ~/.local/share/icons/hicolor/256x256/apps/petitplanet.png
# Hyprland: remove ~/.config/hypr/petitplanet.lua and its require line in hyprland.lua
```

`~/.local/share/umu` is shared across all umu games—only delete it if unused.

## Disclaimer & license

Not affiliated with miHoYo / HoYoverse / COGNOSPHERE. This repo only provides setup scripts for the official Windows client and neither includes nor modifies any game files; playing on an unsupported platform is at your own risk. Scripts and docs are licensed under [MIT](LICENSE); [umu-launcher](https://github.com/Open-Wine-Components/umu-launcher) (GPL-3.0), [GE-Proton](https://github.com/GloriousEggroll/proton-ge-custom), Steam Linux Runtime, and HoYoPlay/Petit Planet are downloaded from their official sources under their respective licenses.

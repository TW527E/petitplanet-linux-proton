[简体中文](README.md) · [繁體中文](README.zh-TW.md) · **English** · [日本語](README.ja.md)

# Playing Petit Planet (星布谷地) on Linux with Proton

> [!NOTE]
> - This project is for **Linux** only. Steam is optional. See [Using a controller with Steam Input](#using-a-controller-with-steam-input) for controller setup. On Windows, install the official client directly.
> - Not affiliated with miHoYo; no game files are included in this repository.
> - Tested only on **Arch Linux (Omarchy) + Hyprland (Wayland) + NVIDIA RTX 3070**. Other desktop environments (GNOME, KDE) and AMD/Intel GPUs are untested, and `hypr/petitplanet.lua` applies to Hyprland only.

Run HoYoPlay and Petit Planet with **umu-launcher + GE-Proton**, either on their own or from your Steam library.

Proton, umu, and the Wine prefix all live in one folder (`~/Games/PetitPlanet` by default), completely separate from Steam and other games. Both umu and GE-Proton are pinned and checksum-verified so a rolling update doesn't quietly break a working setup.

The game itself can sit on another drive while HoYoPlay still handles updates normally. Native Wayland (`winewayland`) is enabled by default to avoid a cutscene freeze I hit on NVIDIA + XWayland, and typing Chinese in game with fcitx5 works (details and the unfixable candidate-box quirk are below).

## What gets created

After running `setup.sh`:

```
~/Games/PetitPlanet/              ← PETIT_HOME (created by setup.sh)
├── petitplanet.sh                ← launcher (copied from this repo)
├── petitplanet.env               ← path config (game dir, Proton version)
├── installer/HoYoPlay_install.exe
├── runtime/
│   ├── umu/umu-run               ← umu-launcher zipapp (pinned)
│   └── GE-Proton11-16-x86_64/    ← GE-Proton (pinned)
├── prefix/                       ← dedicated Wine prefix for this game
│   └── drive_c/Program Files/HoYoPlay/
│       └── games → /mnt/data/Games/PetitPlanet   ← symlink to another drive
└── logs/                         ← Proton logs

/mnt/data/Games/PetitPlanet/      ← PETIT_GAME_DIR (game data, tens of GB)
```

The only piece outside that folder is the Steam Linux Runtime container umu pulls (`~/.local/share/umu/steamrt4`, ~300 MB), shared by all umu games.

What's in this repo: `setup.sh` builds the environment, `petitplanet.sh` is the daily launcher, `hypr/petitplanet.lua` has the Hyprland window rules, `applications/petitplanet.desktop` is the menu entry template, and `tools/freeze-recorder.sh` is the small script I wrote to catch the cutscene freeze.

## What you need

An x86_64 Linux box with a Vulkan driver. Budget about 1.5 GB for the environment itself and at least 50 GB for the game.

Packages: `curl`, `tar`, `7z` (`7zip` or `p7zip`), `python3`, plus `imagemagick` if you want a menu icon. On Arch / Omarchy:

```bash
sudo pacman -S --needed curl tar 7zip python imagemagick
```

Download the official Windows installer (`PetitPlanet_install_ua_xxxxxxxx.exe`) from the Petit Planet website beforehand.

For CJK input in game, you need a Wayland compositor with `text-input-v3` and an input method. I use **fcitx5**.

## How to set it up

### Step 1: Clone the repo and grab the official installer

Clone the repo and put the downloaded Windows installer somewhere handy like `~/Downloads`:

```bash
git clone https://github.com/TW527E/petitplanet-linux-proton.git ~/Projects/petitplanet-linux-proton
cd ~/Projects/petitplanet-linux-proton
```

### Step 2: Run setup.sh

Point `setup.sh` at the installer, and pass `--game-dir` if you want the game on another drive:

```bash
./setup.sh --installer ~/Downloads/PetitPlanet_install_ua_xxxxxxxx.exe \
           --game-dir /mnt/data/Games/PetitPlanet
```

Skip `--game-dir` to keep everything under `<home>/games`. Other flags: `--home` (default `~/Games/PetitPlanet`), `--proton` (default `GE-Proton11-16`), `--no-desktop` (skip the menu entry), and `--no-install` (set up the runtime only, don't install HoYoPlay).

`setup.sh` downloads and verifies umu-launcher and GE-Proton, copies `petitplanet.sh`, writes `petitplanet.env`, creates the prefix, unpacks the installer from Linux straight into `C:\Program Files\HoYoPlay`, symlinks `games` to `--game-dir`, and creates the menu entry and icon.

On the very first run, umu downloads ~300 MB for the Steam Linux Runtime, so sitting there for a few minutes is normal.

### Step 3: Add Hyprland window rules (Hyprland users)

Copy the rules over and reload:

```bash
cp hypr/petitplanet.lua ~/.config/hypr/petitplanet.lua
echo 'require("hypr.petitplanet")' >> ~/.config/hypr/hyprland.lua
hyprctl reload && hyprctl configerrors
```

HoYoPlay is a fixed-size CEF window. If Hyprland tiles it, only the top half renders and the rest goes black, so it has to float and center. Under native Wayland it also gets an extra 30 px black strip at the bottom, which the second rule trims off by pinning the main window to its content size.

**Edit `scale` at the top of `petitplanet.lua` before reloading** to match `scale` in `hyprctl monitors`. HoYoPlay's content is always 1280×720 physical pixels, so the rule divides by `scale` for logical pixels (on my 1.25× monitor that works out to 1024×576; use `1` for unscaled).

This uses Hyprland's Lua config format (what Omarchy uses). On the older `hyprland.conf`, the rough equivalent is `windowrule = float, center, class:^(hyp\.exe|steam_app_[0-9]+)$, title:^(Dialog - )?HoYoPlay$` and `windowrule = size 1024 576, class:^(hyp\.exe|steam_app_[0-9]+)$, title:^(HoYoPlay)$`—exact syntax shifts between Hyprland versions, so check the wiki if it complains.

### Step 4: Launch HoYoPlay and download the game

Pick "Petit Planet" from your app menu, or run:

```bash
~/Games/PetitPlanet/petitplanet.sh
```

Click **Get Game** and accept the terms yourself.

**Leave the install path alone** (`C:\Program Files\HoYoPlay\games\Petit Planet Game`). It's already symlinked to `--game-dir` and the free-space check reads that drive directly. Click **Start Installation** and wait for the download.

Don't bother trying to select another drive in Wine's file picker. That dialog expects a *file*, refuses to pick an empty folder, and bypassing the symlink just dumps the game back onto C:.

### Step 5: Play

Click **Start Game** once the download finishes.

You'll see anti-cheat kernel driver errors like `initDriver Failed` in the logs. Wine can't load Windows kernel drivers; Genshin throws the same error and plays fine.

## Using a controller with Steam Input

Steam Input maps controller buttons and sticks to keyboard and mouse actions. The Steam shortcut uses the same GE-Proton build, prefix, and game files. HoYoPlay still handles updates.

If you installed an older version, run `install -m 0755 petitplanet.sh ~/Games/PetitPlanet/petitplanet.sh` from the updated repo. Adjust the destination if you used `--home`. On Hyprland, update the window rules from step 3 as well, keeping your own `scale` setting.

1. Quit HoYoPlay completely, including its tray icon, and connect your controller. In Steam, choose **Games → Add a Non-Steam Game to My Library**.
2. Browse to the installed `~/Games/PetitPlanet/petitplanet.sh` and name the shortcut `Petit Planet`. Leave launch options blank and keep the Steam Overlay enabled. Avoid selecting a Windows `.exe` or forcing a Steam Play compatibility tool. The script already starts Proton.
3. Under **Properties → Controller**, enable Steam Input. Open **Controller Layout → Community Layouts** and apply a keyboard and mouse layout. If none appear, try naming the shortcut `星布谷地` or use the **Keyboard (WASD) and Mouse** template.
4. Click **Play** in Steam, then **Start Game** in HoYoPlay. If Steam still shows the game as running after you quit, exit HoYoPlay from the system tray.

If the controller stays on the desktop layout, set Steam's launch options to `PETIT_WAYLAND=0 %command%` and relaunch to try XWayland. This can bring back the cutscene freeze on some NVIDIA systems. Clear the launch options to restore the default.

## Day-to-day usage

Normally you just open it from the app menu. From the terminal, `petitplanet.sh` has a few subcommands:

```bash
P=~/Games/PetitPlanet/petitplanet.sh
$P                 # launch HoYoPlay
$P info            # paths, versions, and Wayland mode
$P kill            # kill everything in this prefix when something hangs
$P run some.exe    # run another exe in this prefix
$P tricks vcrun2022  # install a winetricks verb into this prefix
$P install         # reinstall / repair HoYoPlay (keeps the downloaded game)
$P trace           # launch HoYoPlay with Wine focus and window event logs
```

For quick overrides, pass env vars inline: `PETIT_WAYLAND=0` drops back to XWayland, `WAYLANDDRV_IME=0` turns off Wayland IME, and `PETIT_GAME_DIR` / `PETIT_PROTON` override `petitplanet.env`.

For debugging, prepend `UMU_LOG=debug` or `PROTON_LOG=1`; logs land in `~/Games/PetitPlanet/logs/`.

## Why it's built this way

### Why umu-launcher and a pinned GE-Proton

[umu-launcher](https://github.com/Open-Wine-Components/umu-launcher) runs Proton inside the Steam Linux Runtime container (pressure-vessel). You get essentially the same runtime as Steam without having Steam open. Even if you add the script to your Steam library, you keep control of the Proton version and the prefix stays separate from Steam's compatdata.

GE-Proton ships extra game fixes and media codecs, and `umu-run winetricks` expects it. Pinning versions keeps a working combo from breaking out of nowhere. When you want to upgrade, rerun `setup.sh --proton <tag>`; the old build stays in `runtime/` so you can revert `PETIT_PROTON` in `petitplanet.env` if anything regresses.

### Why not run the official installer directly

I ran the official installer first and immediately hit "Failed to unzip file. Please try again." under Wine.

Turns out the installer dumps its bundled `app.7z` and `7z.exe` into `%TEMP%` and invokes 7z. Running that exact `7z.exe` by hand on the exact same archive in the same prefix worked fine, and the archive was intact—the failure was in the installer's own wrapper.

Since the `.exe` installer is just a 7z container (`7z l PetitPlanet_install_*.exe` lists it directly), `petitplanet.sh install` unpacks it from Linux into `C:\Program Files\HoYoPlay`, copies `launcher.exe` from the version folder to the root, and writes `HKLM\...\Uninstall\HYP_1_0_global\InstallPath`. The result is identical to a Windows install and `HYUpdater` updates it normally afterwards.

### Why symlink the game to another drive

My SSD didn't have room for tens of gigabytes, so I wanted the game on `/mnt/data` (an ext4 2 TB mechanical HDD). Mapping a `G:` drive in Wine was my first try, until **Custom installation path** opened Wine's file picker—which only accepts files and flat-out refused to select an empty folder.

Symlinking HoYoPlay's default `games` directory solved it cleanly:

```
C:\Program Files\HoYoPlay\games → /mnt/data/Games/PetitPlanet
```

Wine follows the symlink, so HoYoPlay immediately saw 1.39 TB free. `petitplanet.sh` also adds that path to `PRESSURE_VESSEL_FILESYSTEMS_RW` so the container can write to it, and checks the symlink on every launch.

Use a native Linux filesystem (ext4, btrfs, xfs) for the game drive—NTFS and exFAT break Proton games over case sensitivity and permissions. A mechanical HDD works fine; loading screens are slower than an SSD, which is a trade-off I can live with.

### Why native Wayland by default

On Proton's default XWayland mode, gameplay itself was fine, except after almost every cutscene the screen froze solid until I switched workspaces and came back.

I left `tools/freeze-recorder.sh` running in the background and launched with `petitplanet.sh trace`. One clean capture told the whole story: for 15 seconds the game hadn't crashed and hadn't lost focus, yet **GPU usage sat at 0%** on the last frame. The instant I switched workspaces and came back—hiding and re-showing the window—GPU usage jumped straight back to 37%.

The stall was in DXVK's swapchain presenting through XWayland on my NVIDIA driver. Flipping on native Wayland (`PROTON_ENABLE_WAYLAND=1`) sends frames straight to Hyprland without touching XWayland. Instead of freezing multiple times in 30 seconds, it ran straight through cutscenes with zero freezes.

Proton keeps XWayland as default because `winewayland` is newer—IME is opt-in and some launchers misbehave—so most games are better off on XWayland. Since Petit Planet hits this NVIDIA + XWayland bug on my setup, I flipped the default here; `PETIT_WAYLAND=0` switches right back if it misbehaves on yours.

Side-by-side on my machine:

| Item | Native Wayland (default) | XWayland (`PETIT_WAYLAND=0`) |
|---|---|---|
| Freeze after cutscenes | Gone | Almost every cutscene until switching workspaces |
| In-game CJK input | fcitx5 works out of the box (`WAYLANDDRV_IME=1`) | Needs XIM set up separately (untested) |
| IME candidate window | Hidden in fullscreen, stuck top-left in windowed | Untested |
| Black strip under HoYoPlay | Yes, trimmed by Step 3 rule | No |
| Black border on announcement popup | Not checked | Yes |

Both native Wayland quirks are already handled here: `winewayland` leaves `zwp_text_input_v3` off by default, so the launcher exports `WAYLANDDRV_IME=1` for fcitx5, and the 30 px unrendered caption strip under HoYoPlay is pinned away by the Step 3 size rule.

## Issues I ran into

| Symptom | Cause | Fix |
|---|---|---|
| Installer says "Failed to unzip file" | Official installer fails to unpack under Wine | Use `petitplanet.sh install` (`setup.sh` already does) |
| HoYoPlay only renders top half, rest black | Window is tiled | Add the float rule in [Step 3](#step-3-add-hyprland-window-rules-hyprland-users) and restart HoYoPlay (rules only affect new windows) |
| Black strip at the bottom of HoYoPlay | Window is 30 px taller than content under native Wayland | Add the [Step 3](#step-3-add-hyprland-window-rules-hyprland-users) rules and match `scale` to your monitor |
| Freezes after cutscenes until switching workspaces | Running on XWayland | Run `petitplanet.sh info` and check for `native`; if XWayland, check `PETIT_WAYLAND=0` or whether you launched outside Wayland |
| No IME candidate box, or stuck at top-left | Hyprland hides IME popups over fullscreen; game never reports cursor position | Can't be fixed here, see [Known issues I can't fix](#known-issues-i-cant-fix) |
| Can't type CJK in game | IME off, or fcitx5 not running | Check `petitplanet.sh info` for `IME=1` and make sure fcitx5 is running; XWayland needs XIM |
| Black border on bottom-right announcement popup | No per-pixel transparency in Wine under XWayland | Cosmetic only; click ✕ to dismiss |
| Can't pick another drive in install dialog | Wine's file picker can't select empty folders | Leave the default path, see [Why symlink the game to another drive](#why-symlink-the-game-to-another-drive) |
| `warning: …games is a real directory` on start | Game was already installed to C: | Move `…/HoYoPlay/games` contents into `PETIT_GAME_DIR`, delete the empty `games` folder, restart to recreate the symlink |
| First launch hangs with no window | umu is downloading Steam Linux Runtime | Wait it out; check `logs/` or terminal output |
| Hung and won't reopen | Leftover Wine processes | Run `petitplanet.sh kill` |

If you want to debug a freeze yourself, run the recorder from this repo:

```bash
tools/freeze-recorder.sh          # leave running, reproduce the freeze, Ctrl+C
```

Requires `socat` and `jq`. It logs Hyprland events plus per-second window state, CPU, and NVIDIA GPU usage (`nvidia-smi`) to `~/Games/PetitPlanet/logs/freeze-*.log`. For Wine-side focus events, start with `petitplanet.sh trace`.

## Known issues I can't fix

The one annoying leftover is the **IME candidate window**: CJK typing works, but in fullscreen the candidate box is invisible, and in windowed mode it stays glued to the top-left corner of the game window.

In fullscreen, the candidate box is a fcitx5 popup drawn by the compositor, and Hyprland doesn't draw IME popups over fullscreen windows ([Hyprland #5399](https://github.com/hyprwm/Hyprland/issues/5399)). I tried telling Hyprland to treat the window as maximized while letting the game think it was fullscreen—the candidate box appeared, sure, but part of the game screen got cropped off, so I went back to real fullscreen.

Getting stuck at the top-left in windowed mode is on the game itself. Logging a typing session with `PROTON_LOG=+imm` captured 26 composition updates and zero calls to `ImmSetCompositionWindow` or `ImmSetCandidateWindow`. Wine never gets a coordinate from the game, so the box lands at `(0, 0)`.

In practice I just blind-type in fullscreen using Space and number keys, and briefly toggle windowed mode if I need to see rare characters.

## What I actually tested

Hardware & versions: **Arch Linux (Omarchy) + Hyprland 0.57 (Wayland) + RTX 3070 (NVIDIA 620.73) + 2560×1440 (scale 1.25) + GE-Proton11-16 + umu-launcher 1.4.4 + HoYoPlay 1.20.1.392 + fcitx5**.

Confirmed working on real hardware: unpacking HoYoPlay from Linux, launcher UI/announcements/network, downloading the game to another drive, launching/logging in/playing, zero cutscene freezes under native Wayland, fcitx5 Chinese input in game, and trimming the HoYoPlay black strip with the Hyprland rule.

Only rough edge left is the IME candidate window above.

## How to remove everything

Kill the prefix first, then delete the folders (double-check your game path before hitting Enter):

```bash
~/Games/PetitPlanet/petitplanet.sh kill
rm -rf ~/Games/PetitPlanet                 # environment
rm -rf /mnt/data/Games/PetitPlanet         # game data (check the path!)
rm -f ~/.local/share/applications/petitplanet.desktop \
      ~/.local/share/icons/hicolor/256x256/apps/petitplanet.png
# Hyprland: remove ~/.config/hypr/petitplanet.lua and the require line in hyprland.lua
```

`~/.local/share/umu` is shared across all umu games—only delete it if you don't use umu for anything else.

## Disclaimer

Not affiliated with miHoYo / HoYoverse / COGNOSPHERE. This repo only contains scripts to run the official Windows client on Linux and neither includes nor modifies any game files. Playing on an unsupported platform is at your own risk.

## License

Scripts and docs in this repo are under the [MIT](LICENSE) license. No third-party code is included.

None of the following is in this repo—they are downloaded from official sources by `setup.sh` or provided by you, under their own licenses:

- [umu-launcher](https://github.com/Open-Wine-Components/umu-launcher) (GPL-3.0)
- [GE-Proton](https://github.com/GloriousEggroll/proton-ge-custom) (each component under its own license)
- Steam Linux Runtime (downloaded by umu)
- HoYoPlay and Petit Planet (proprietary software by miHoYo)

[简体中文](README.md) · [繁體中文](README.zh-TW.md) · **English** · [日本語](README.ja.md)

# Playing Petit Planet (星布谷地) on Linux with Proton

> [!NOTE]
> This is for **Linux** only. You don't need Steam, and it won't touch your existing Steam setup. If you're on Windows, just run the official installer.
> This project is not affiliated with miHoYo and does not include any game files.
> I only tested this on **Arch Linux (Omarchy) + Hyprland (Wayland) + NVIDIA RTX 3070**. Other desktops (GNOME, KDE, etc.) and AMD/Intel GPUs are untested, and `hypr/petitplanet.lua` is Hyprland-only.

These scripts let you run miHoYo's HoYoPlay launcher and Petit Planet on Linux with **umu-launcher + GE-Proton**, completely separate from Steam.

Everything (Proton, umu, and the Wine prefix) stays inside one folder (`~/Games/PetitPlanet` by default), so it doesn't depend on Steam and doesn't share a prefix with any other game. Both umu and GE-Proton are pinned to specific versions and checksum-verified, so a random system or Steam update won't break a working setup.

If your SSD is tight on space like mine, you can put the game itself on another drive, and HoYoPlay will still update both the launcher and the game normally. It also defaults to native Wayland (`winewayland`) to dodge a freeze I hit on NVIDIA + XWayland after cutscenes, and typing Chinese in game with fcitx5 works too (see [What I actually tested](#what-i-actually-tested) and [Known issues I can't fix](#known-issues-i-cant-fix)).

## What gets created

After running `setup.sh`, the folder layout looks like this:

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

The only thing stored outside that folder is the Steam Linux Runtime container that umu downloads (`~/.local/share/umu/steamrt4`, around 300 MB), which is shared across all umu games.

The repo itself is small: `setup.sh` builds the whole environment, `petitplanet.sh` is the launcher that gets copied into your environment folder, `hypr/petitplanet.lua` has the Hyprland window rules, `applications/petitplanet.desktop` is the app menu template, and `tools/freeze-recorder.sh` is the diagnostic script I wrote while hunting down the cutscene freeze.

## What you need

You'll need an x86_64 Linux machine with a Vulkan driver, roughly 1.5 GB of free space for the environment, and at least 50 GB for the game itself.

On the package side, you need `curl`, `tar`, `7z` (`7zip` or `p7zip`), and `python3`, plus `imagemagick` if you want an app menu icon generated. On Arch / Omarchy:

```bash
sudo pacman -S --needed curl tar 7zip python imagemagick
```

You also need to download the official Windows installer (`PetitPlanet_install_ua_xxxxxxxx.exe`) from the Petit Planet website beforehand.

If you want to type Chinese/Japanese in game, you need a Wayland compositor that supports `text-input-v3` and an input method. I tested with **fcitx5**.

## How to set it up

### Step 1: Clone the repo and grab the official installer

Clone this repo and download the Windows installer from the official site into `~/Downloads` (or wherever you prefer):

```bash
git clone https://github.com/TW527E/petitplanet-linux-proton.git ~/Projects/petitplanet-linux-proton
cd ~/Projects/petitplanet-linux-proton
```

### Step 2: Run setup.sh

Pass the installer path to `setup.sh`. If you want the game data on another drive, add `--game-dir`:

```bash
./setup.sh --installer ~/Downloads/PetitPlanet_install_ua_xxxxxxxx.exe \
           --game-dir /mnt/data/Games/PetitPlanet
```

If you don't need a separate drive, leave out `--game-dir` and it will default to `<home>/games`. Other useful flags are `--home` (change the environment folder, default `~/Games/PetitPlanet`), `--proton` (pick a different GE-Proton release, default `GE-Proton11-16`), `--no-desktop` (skip creating the app launcher entry), and `--no-install` (only set up the runtime, don't install HoYoPlay yet).

The script downloads and checksum-verifies umu-launcher and GE-Proton, copies `petitplanet.sh` over, writes `petitplanet.env`, creates the prefix, unpacks the installer from Linux straight into `C:\Program Files\HoYoPlay`, links `games` to your `--game-dir`, and creates the app menu entry and icon.

On the first run, umu will download the Steam Linux Runtime (~300 MB), so it's normal for it to sit there for a few minutes.

### Step 3: Add Hyprland window rules (Hyprland users)

If you use Hyprland like I do, copy the rules over and reload:

```bash
cp hypr/petitplanet.lua ~/.config/hypr/petitplanet.lua
echo 'require("hypr.petitplanet")' >> ~/.config/hypr/hyprland.lua
hyprctl reload && hyprctl configerrors
```

This fixes two things: first, it floats and centers HoYoPlay, because HoYoPlay is a fixed-size CEF window that only renders the top half and turns the rest black if tiled; second, it pins the main window to its actual content size to get rid of a 30 px black strip at the bottom under native Wayland.

**Edit `scale` at the top of `petitplanet.lua` first** to match the monitor HoYoPlay opens on (check `scale` in `hyprctl monitors`). HoYoPlay's content is always 1280×720 physical pixels, and the rule divides by `scale` to get logical pixels. Use `1` if your monitor isn't scaled.

Note that this file uses Hyprland's Lua config format (what Omarchy uses). If you're on the older `hyprland.conf` format, the rough equivalent is `windowrule = float, center, class:^(hyp\.exe)$` and `windowrule = size 1024 576, class:^(hyp\.exe)$, title:^(HoYoPlay)$` (exact syntax varies by Hyprland version, so double-check the wiki).

### Step 4: Launch HoYoPlay and download the game

Start the launcher from the terminal or pick "Petit Planet" from your app menu:

```bash
~/Games/PetitPlanet/petitplanet.sh
```

Click **Get Game** and read and accept the terms yourself.

**Don't change the install path.** Leave it at the default `C:\Program Files\HoYoPlay\games\Petit Planet Game`—that folder is already symlinked to your `--game-dir`, and the free-space check will report that drive's capacity. Then click **Start Installation** and wait for the download to finish.

Don't try to pick another drive through Wine's file picker. That dialog expects a *file*, can't select an empty folder, and bypassing the symlink puts the game back on C:.

### Step 5: Play

Once the download finishes, click **Start Game** in HoYoPlay.

You'll see anti-cheat kernel driver errors like `initDriver Failed` in the logs on startup. Wine can't load Windows kernel drivers; Genshin does the same thing and the game runs fine.

## Day-to-day usage

Normally you just launch it from your app menu or run `petitplanet.sh`. It also has a few handy subcommands:

```bash
P=~/Games/PetitPlanet/petitplanet.sh
$P                 # launch HoYoPlay
$P info            # show current paths, versions, and Wayland mode
$P kill            # kill everything in this prefix (handy when something hangs)
$P run some.exe    # run another exe inside the same prefix
$P tricks vcrun2022  # install a winetricks component into this prefix
$P install         # reinstall or repair HoYoPlay (keeps your downloaded game)
$P trace           # launch HoYoPlay with Wine focus and window event logging
```

You can also override settings on the fly with environment variables: `PETIT_WAYLAND=0` switches back to XWayland, `WAYLANDDRV_IME=0` disables native Wayland IME integration, and `PETIT_GAME_DIR` / `PETIT_PROTON` override what's in `petitplanet.env`.

For debugging, prepend `UMU_LOG=debug` or `PROTON_LOG=1`; logs end up in `~/Games/PetitPlanet/logs/`.

## Why it's built this way

### Why umu-launcher and a pinned GE-Proton

[umu-launcher](https://github.com/Open-Wine-Components/umu-launcher) runs Proton inside the Steam Linux Runtime container (pressure-vessel), giving you almost the exact same environment as Steam without having Steam open, while letting you manage the prefix and Proton version yourself. It's way more stable than system Wine (which changes every Arch rolling update) and cleaner than adding a non-Steam game (nothing gets mixed into Steam's compatdata).

GE-Proton includes extra game fixes and media codecs, and umu expects it (`umu-run winetricks` requires GE-Proton or UMU-Proton). Pinning versions keeps a known-working setup from quietly breaking on an update. When you want to upgrade, rerun `setup.sh --proton <new-tag>`; the old version stays in `runtime/`, so you can roll back anytime by editing `PETIT_PROTON` in `petitplanet.env`.

### Why not run the official installer directly

I tried running the official installer first, and it immediately threw "Failed to unzip file. Please try again." under Wine.

Digging into it, the installer extracts an embedded `app.7z` and `7z.exe` into `%TEMP%` and calls `7z.exe`. Running that exact same `7z.exe` by hand on that exact same archive inside the same prefix worked fine, and the archive wasn't corrupted—so it was the installer's own wrapper logic choking under Wine.

Since the `.exe` installer itself is just a 7z container (`7z l PetitPlanet_install_*.exe` lists everything inside), `petitplanet.sh install` simply unpacks it from Linux into `C:\Program Files\HoYoPlay`, copies `launcher.exe` from the version folder to the root, and writes the `HKLM\...\Uninstall\HYP_1_0_global\InstallPath` registry key that HoYoPlay looks for.

You end up with the exact same HoYoPlay installation as Windows, and `HYUpdater` keeps updating it normally afterwards.

### Why symlink the game to another drive

I wanted to install the game on `/mnt/data`, so I first mapped a `G:` drive in Wine. Turns out clicking **Custom installation path** in HoYoPlay opens a Wine file dialog that expects a file and won't let you pick an empty folder.

So instead, we just symlink HoYoPlay's default `games` folder straight to the target drive:

```
C:\Program Files\HoYoPlay\games → /mnt/data/Games/PetitPlanet
```

Wine follows the symlink, so HoYoPlay's disk-space check sees the target drive's free space. `petitplanet.sh` also adds that directory to `PRESSURE_VESSEL_FILESYSTEMS_RW` so the container can read and write it, and checks the symlink on every launch in case it ever disappears.

Make sure the game drive uses a native Linux filesystem (ext4, btrfs, xfs, etc.)—NTFS and exFAT cause case-sensitivity and permission headaches under Proton. Mine is on an ext4 mechanical hard drive (HDD); it works fine, just slower on loading screens than an SSD.

### Why native Wayland by default

On Proton's default XWayland mode, the game played fine until a cutscene ended—then the screen froze solid until I switched to another workspace and back.

I wrote `tools/freeze-recorder.sh` and ran `petitplanet.sh trace` to catch it in the act. During the freeze, the game hadn't crashed and nothing had stolen focus, yet **GPU usage dropped straight to 0%** and stayed on the last frame. Switching workspaces hid and re-showed the window, forcing XWayland to rebuild its presentation path, and GPU usage immediately jumped back up.

In short, DXVK's swapchain was stalling while presenting through XWayland on my NVIDIA driver. Turning on native Wayland (`PROTON_ENABLE_WAYLAND=1`) lets Wine hand frames straight to Hyprland without touching XWayland, and the cutscene freeze hasn't happened once since.

Proton still defaults to XWayland because `winewayland` is newer—some features have to be opted into (like IME), and a few launchers behave oddly, so XWayland is safer for most games. Since Petit Planet hits this NVIDIA + XWayland bug on my setup, I flipped the default here; if it causes trouble on yours, `PETIT_WAYLAND=0` switches right back.

Here's how the two modes compared on my machine:

| Item | Native Wayland (default) | XWayland (`PETIT_WAYLAND=0`) |
|---|---|---|
| Freeze after cutscenes | Gone completely | Happens almost every time until switching workspaces |
| In-game CJK input | Works directly with fcitx5 (`WAYLANDDRV_IME=1`) | Needs XIM configured separately (untested) |
| IME candidate window | Hidden in fullscreen, stuck top-left in windowed | Untested |
| Black strip under HoYoPlay | Yes, fixed by Step 3 Hyprland rule | No |
| Black frame on announcement popup | Not checked | Yes |

The two side effects of native Wayland are already handled: `winewayland` leaves IME support (`zwp_text_input_v3`) off by default, so the launcher sets `WAYLANDDRV_IME=1`; and the extra 30 px black strip under HoYoPlay is fixed by the size rule in Step 3.

## Issues I ran into

| Symptom | Cause | Fix |
|---|---|---|
| Installer says "Failed to unzip file" | Official installer's unpack step fails under Wine | Use `petitplanet.sh install` (`setup.sh` already does this) |
| HoYoPlay only renders the top half, rest is black | Window is being tiled | Add the float rule in [Step 3](#step-3-add-hyprland-window-rules-hyprland-users) and restart HoYoPlay (rules only apply to new windows) |
| Black strip at the bottom of HoYoPlay | Window is 30 px taller than its content under native Wayland | Add the [Step 3](#step-3-add-hyprland-window-rules-hyprland-users) rules and check that `scale` matches your monitor |
| Screen freezes after cutscenes until switching workspaces | Game is running under XWayland | Run `petitplanet.sh info` and check for `native`; if it says XWayland, make sure `PETIT_WAYLAND=0` isn't set and you launched from a Wayland session |
| No IME candidate window, or stuck at top-left | Hyprland doesn't draw IME popups over fullscreen windows; the game never reports text box coordinates | Can't be fixed here, see [Known issues I can't fix](#known-issues-i-cant-fix) |
| Can't type CJK text in game | IME integration is off, or fcitx5 isn't running | Check that `petitplanet.sh info` shows `IME=1` and fcitx5 is running; under XWayland you need XIM |
| Black border around the bottom-right announcement popup | Wine lacks per-pixel transparency under XWayland | Cosmetic only, just click ✕ to close it |
| Can't pick another drive in the install path dialog | Wine's file dialog can't pick an empty folder | Don't change the path; keep the default as explained in [Why symlink the game to another drive](#why-symlink-the-game-to-another-drive) |
| `warning: …games is a real directory` on launch | Game was previously installed to C: with the default path | Move everything from `…/HoYoPlay/games` into `PETIT_GAME_DIR`, delete the empty `games` folder, and launch again to recreate the symlink |
| First launch hangs with no window | umu is downloading Steam Linux Runtime | Wait for it to finish; check `logs/` or terminal output |
| Game or launcher stuck and won't reopen | Leftover Wine processes didn't exit | Run `petitplanet.sh kill` |

If you run into a freeze and want to capture what happened, you can use the recorder in this repo:

```bash
tools/freeze-recorder.sh          # leave running, reproduce the freeze, then Ctrl+C
```

It needs `socat` and `jq`, and logs Hyprland events along with per-second window state, CPU usage, and NVIDIA GPU usage (`nvidia-smi`) into `~/Games/PetitPlanet/logs/freeze-*.log`. To inspect Wine-side focus events, launch with `petitplanet.sh trace`.

## Known issues I can't fix

The one annoying thing I can't fix from outside is the **IME candidate window**: you can type CJK text in game, but in fullscreen the candidate box is completely invisible, and in windowed mode it's glued to the top-left corner of the game window.

It's actually two separate issues colliding. In fullscreen, the candidate box is a fcitx5 popup drawn by the compositor, and Hyprland doesn't render IME popups over fullscreen windows ([Hyprland #5399](https://github.com/hyprwm/Hyprland/issues/5399)). I tried telling Hyprland to treat it as maximized while letting the game think it's fullscreen—the candidate box showed up, but part of the game screen got cropped off, which wasn't worth it.

As for sticking to the top-left in windowed mode, logging with `PROTON_LOG=+imm` showed the game never once calls `ImmSetCompositionWindow` or `ImmSetCandidateWindow` to tell Windows where the text box is. Wine has no coordinates to pass along, so the candidate box lands at `(0, 0)`.

In practice, I just type normally in fullscreen and pick candidates with Space or number keys, and briefly switch to windowed mode if I really need to see the candidate list.

## What I actually tested

Tested on: **Arch Linux (Omarchy) + Hyprland 0.57 (Wayland) + RTX 3070 (NVIDIA 620.73) + 2560×1440 (scale 1.25) + GE-Proton11-16 + umu-launcher 1.4.4 + HoYoPlay 1.20.1.392 + fcitx5**.

Everything working on real hardware: unpacking and installing HoYoPlay from Linux, HoYoPlay UI/announcements/network, downloading the game to another drive, launching/logging in/playing, no cutscene freezes under native Wayland, in-game Chinese input with fcitx5, and removing the black strip under HoYoPlay via the Hyprland rule.

The only rough edge is the IME candidate window mentioned above.

## How to remove everything

Kill the prefix processes first, then remove the environment and game folders (double-check the game path before running `rm -rf`):

```bash
~/Games/PetitPlanet/petitplanet.sh kill
rm -rf ~/Games/PetitPlanet                 # environment folder
rm -rf /mnt/data/Games/PetitPlanet         # game data (check the path!)
rm -f ~/.local/share/applications/petitplanet.desktop \
      ~/.local/share/icons/hicolor/256x256/apps/petitplanet.png
# Hyprland: also delete ~/.config/hypr/petitplanet.lua and the require line in hyprland.lua
```

`~/.local/share/umu` is shared by all umu games, so only delete it if you don't have any other umu games installed.

## Disclaimer

This project has nothing to do with miHoYo / HoYoverse / COGNOSPHERE. It only provides setup scripts to run the official Windows client on Linux and neither includes nor modifies any game files. Playing on an unsupported platform is at your own risk regarding your account.

## License

The scripts and documentation in this repo are released under the [MIT](LICENSE) license. No third-party code is included.

None of the following is in this repo—they are either downloaded from official sources by `setup.sh` or supplied by you, and remain under their respective licenses:

- [umu-launcher](https://github.com/Open-Wine-Components/umu-launcher) (GPL-3.0)
- [GE-Proton](https://github.com/GloriousEggroll/proton-ge-custom) (each component under its own license)
- Steam Linux Runtime (downloaded by umu)
- HoYoPlay and Petit Planet (proprietary software by miHoYo)

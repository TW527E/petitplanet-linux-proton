**简体中文** · [繁體中文](README.zh-TW.md) · [English](README.en.md) · [日本語](README.ja.md)

# 在 Linux 上用 Proton 游玩《星布谷地》（Petit Planet）

> [!NOTE]
> - 本项目仅适用于 **Linux**。Steam 为可选项，想用手柄可参考[通过 Steam 输入使用手柄](#通过-steam-输入使用手柄)。Windows 用户直接安装官方版本即可。
> - 本项目与米哈游无关，repo 内不包含任何游戏文件。
> - 目前仅在 **Arch Linux（Omarchy）+ Hyprland（Wayland）+ NVIDIA RTX 3070** 上实测过，未测试 GNOME、KDE 或 AMD／Intel 显卡。`hypr/petitplanet.lua` 也仅适用于 Hyprland。

使用 **umu-launcher + GE-Proton** 运行米哈游的 HoYoPlay 启动器与《星布谷地》，可以独立启动，也可以从 Steam 库启动。

整个运行环境（Proton、umu 与 Wine prefix）都集中在同一个文件夹（默认为 `~/Games/PetitPlanet`），不依赖 Steam 客户端，也不与其他游戏共用 prefix。umu 与 GE-Proton 皆锁定版本并校验 checksum，避免系统或 Steam 更新意外破坏可正常运行的组合。

游戏本体可以安装到另一块硬盘，启动器与游戏的后续更新仍由 HoYoPlay 自行处理。脚本默认启用原生 Wayland（winewayland），以避开 NVIDIA + XWayland 下过场动画结束后画面冻结的问题；游戏内使用 fcitx5 输入中文也已实测可用（详见[实测结果](#实测结果)与[已知问题](#已知问题)）。

## 目录结构

运行完 `setup.sh` 后，文件夹结构如下：

```
~/Games/PetitPlanet/              ← PETIT_HOME（由 setup.sh 创建）
├── petitplanet.sh                ← 启动器（从本 repo 拷贝）
├── petitplanet.env               ← 路径设置（游戏目录、Proton 版本）
├── installer/HoYoPlay_install.exe
├── runtime/
│   ├── umu/umu-run               ← umu-launcher zipapp（固定版本）
│   └── GE-Proton11-16-x86_64/    ← GE-Proton（固定版本）
├── prefix/                       ← 专属 Wine prefix（drive_c 在此）
│   └── drive_c/Program Files/HoYoPlay/
│       └── games → /mnt/data/Games/PetitPlanet   ← 链接到另一块硬盘
└── logs/                         ← Proton 日志文件

/mnt/data/Games/PetitPlanet/      ← PETIT_GAME_DIR（游戏本体，数十 GB）
```

唯一位于文件夹外部的是 umu 自动下载的 Steam Linux Runtime 容器（`~/.local/share/umu/steamrt4`，约 300 MB），由所有 umu 游戏共用。

本 repo 包含五个主要文件：`setup.sh` 负责一次建好整个环境，`petitplanet.sh` 是日常启动器，`hypr/petitplanet.lua` 为 Hyprland 窗口规则，`applications/petitplanet.desktop` 为应用程序菜单模板，`tools/freeze-recorder.sh` 则是排查画面冻结时使用的记录工具。

## 系统需求

需要 x86_64 Linux 系统与 Vulkan 驱动。环境本身约占 1.5 GB，游戏本体需另外预留至少 50 GB 空间。

软件包需要 `curl`、`tar`、`7z`（`7zip` 或 `p7zip`）与 `python3`；若需要生成应用程序菜单图标，可再安装 `imagemagick`。Arch / Omarchy 可直接运行：

```bash
sudo pacman -S --needed curl tar 7zip python imagemagick
```

安装前请先到《星布谷地》官网下载 Windows 版安装包（文件名类似 `PetitPlanet_install_ua_xxxxxxxx.exe`）。

若需在游戏内输入中文，系统需要支持 `text-input-v3` 的 Wayland 合成器与输入法；我这边是以 **fcitx5** 实测。

## 安装步骤

### 第一步，下载 repo 与官方安装包

先将本 repo clone 到本地，并将官网下载的 Windows 版安装包放在 `~/Downloads`（或任意目录）：

```bash
git clone https://github.com/TW527E/petitplanet-linux-proton.git ~/Projects/petitplanet-linux-proton
cd ~/Projects/petitplanet-linux-proton
```

### 第二步，运行 setup.sh

指定官方安装包路径并运行 `setup.sh`；若想把游戏本体放到另一块硬盘，请一并加上 `--game-dir`：

```bash
./setup.sh --installer ~/Downloads/PetitPlanet_install_ua_xxxxxxxx.exe \
           --game-dir /mnt/data/Games/PetitPlanet
```

不需指定另一块硬盘时可省略 `--game-dir`，默认会放在 `<home>/games`。其他可用参数包含 `--home`（变更环境文件夹，默认 `~/Games/PetitPlanet`）、`--proton`（更换 GE-Proton 版本，默认 `GE-Proton11-16`）、`--no-desktop`（不创建应用程序菜单项）与 `--no-install`（只准备 runtime，先不安装 HoYoPlay）。

脚本会依次下载 umu-launcher 与 GE-Proton 并校验 checksum，拷贝 `petitplanet.sh` 与写入 `petitplanet.env`，创建 prefix 后直接从 Linux 端将安装包解压到 `C:\Program Files\HoYoPlay`，建立指向 `--game-dir` 的 `games` 链接，最后创建「星布谷地」的菜单项与图标。

首次运行时 umu 会下载约 300 MB 的 Steam Linux Runtime，需要等待几分钟。

### 第三步，加入 Hyprland 窗口规则（Hyprland 用户）

将窗口规则拷贝到 Hyprland 配置目录并重新加载：

```bash
cp hypr/petitplanet.lua ~/.config/hypr/petitplanet.lua
echo 'require("hypr.petitplanet")' >> ~/.config/hypr/hyprland.lua
hyprctl reload && hyprctl configerrors
```

HoYoPlay 是固定大小的 CEF 窗口，被平铺拉伸时只会绘制上半部、其余全黑，因此需要设为浮动并居中。此外，在原生 Wayland 下主窗口底部会多出一条 30 px 的黑边，这份规则也会将主窗口锁定在内容的实际大小。

**重新加载前请先修改 `petitplanet.lua` 开头的 `scale`**，填入 HoYoPlay 所在屏幕的缩放比例（见 `hyprctl monitors` 的 `scale`）。HoYoPlay 内容固定为 1280×720 物理像素，规则会除以 `scale` 换算成逻辑尺寸（在我的 1.25 缩放屏幕上是 1024×576；未缩放的屏幕填 `1`）。

这份规则采用 Hyprland 的 Lua 配置格式（Omarchy 目前使用的格式）。若仍使用旧版 `hyprland.conf`，大致对应 `windowrule = float, center, class:^(hyp\.exe|steam_app_[0-9]+)$, title:^(Dialog - )?HoYoPlay$` 与 `windowrule = size 1024 576, class:^(hyp\.exe|steam_app_[0-9]+)$, title:^(HoYoPlay)$`（语法随 Hyprland 版本略有差异，请对照官方 wiki）。

### 第四步，启动 HoYoPlay 并下载游戏

从应用程序菜单点击「星布谷地」，或在终端运行：

```bash
~/Games/PetitPlanet/petitplanet.sh
```

点击 **获取游戏（Get Game）**，自行阅读并同意用户协议。

**请保持默认安装路径**（`C:\Program Files\HoYoPlay\games\Petit Planet Game`）不要修改。这个目录已经链接到 `--game-dir`，剩余空间检查也会直接显示目标硬盘容量。确认后点击 **开始安装（Start Installation）** 等待下载完成。

不要在 Wine 的文件选择器里选择其他盘符。该对话框要求选择「文件」，无法选择空文件夹，绕过链接反而会把游戏装回 C 盘。

### 第五步，开始游戏

下载完成后，在 HoYoPlay 点击 **开始游戏（Start Game）** 即可游玩。

启动时日志会出现反作弊内核驱动 `initDriver Failed` 类型的消息。Wine 无法加载 Windows 内核驱动，这属于正常现象（原神亦同），不影响游戏运行。

## 通过 Steam 输入使用手柄

Steam 输入（Steam Input）可以把手柄操作映射到键盘和鼠标。从 Steam 启动时仍沿用原来的 GE-Proton、prefix 和游戏文件，更新由 HoYoPlay 处理。

如果已安装旧版，在新版 repo 目录运行 `install -m 0755 petitplanet.sh ~/Games/PetitPlanet/petitplanet.sh` 即可更新脚本。用过 `--home` 请换成实际路径。Hyprland 用户请同步更新第三步的窗口规则，保留自己的 `scale` 设置。

1. 完全退出 HoYoPlay（包括系统托盘），连接手柄。在 Steam 的「游戏」菜单中选择「添加非 Steam 游戏到我的库」。
2. 浏览并选择安装后的 `~/Games/PetitPlanet/petitplanet.sh`，将快捷方式命名为 `Petit Planet`。启动选项留空，保持 Steam 界面开启。请勿选择 Windows 的 `.exe` 或强制使用 Steam Play 兼容性工具，脚本已负责启动 Proton。
3. 在快捷方式的「属性 → 控制器」中启用 Steam 输入，再从控制器布局中应用社区的键鼠布局。找不到时，试着将快捷方式改名为 `星布谷地`，或使用「键盘（WASD）和鼠标」模板。
4. 从 Steam 点击「开始游戏」，再在 HoYoPlay 中点击「开始游戏」。退出游戏后如果 Steam 仍显示运行中，请一并退出系统托盘中的 HoYoPlay。

如果手柄仍使用桌面布局，可在 Steam 的启动选项中填入 `PETIT_WAYLAND=0 %command%`，重启游戏改用 XWayland。部分 NVIDIA 环境可能再次遇到过场动画冻结，清空启动选项即可恢复默认值。

## 日常使用

平常直接从应用程序菜单启动即可。在终端中，`petitplanet.sh` 亦提供几个子命令：

```bash
P=~/Games/PetitPlanet/petitplanet.sh
$P                 # 启动 HoYoPlay
$P info            # 显示路径、版本与 Wayland 模式
$P kill            # 强制结束这个 prefix 内的所有进程（卡住时使用）
$P run some.exe    # 在同一个 prefix 内运行其他 exe
$P tricks vcrun2022  # 在这个 prefix 安装 winetricks 组件
$P install         # 重新安装／修复 HoYoPlay（不影响已下载的游戏）
$P trace           # 开启 Wine 焦点与窗口事件日志并启动 HoYoPlay
```

若要临时覆盖设置，可在命令前加上环境变量：`PETIT_WAYLAND=0` 可切回 XWayland，`WAYLANDDRV_IME=0` 可关闭原生 Wayland 的输入法集成，`PETIT_GAME_DIR` 与 `PETIT_PROTON` 则可覆盖 `petitplanet.env` 中的路径设置。

调试时可加上 `UMU_LOG=debug` 或 `PROTON_LOG=1`，日志文件会写入 `~/Games/PetitPlanet/logs/`。

## 设计说明

### 为什么使用 umu-launcher 与固定版本的 GE-Proton

[umu-launcher](https://github.com/Open-Wine-Components/umu-launcher) 会在 Steam Linux Runtime 容器（pressure-vessel）中运行 Proton，提供与 Steam 几乎相同的运行环境，平时不需要开启 Steam。即使把脚本添加到 Steam 库，prefix 与 Proton 版本仍由本项目管理，与 Steam 的 compatdata 分开存放。

GE-Proton 包含额外的游戏修正与媒体编解码器，`umu-run winetricks` 也预期搭配它使用。固定版本是为了让已验证可用的组合保持不变；需要升级时重新运行 `setup.sh --proton <新版本>` 即可，旧版本会保留在 `runtime/` 内，若有异常可随时修改 `petitplanet.env` 中的 `PETIT_PROTON` 切回。

### 为什么不直接运行官方安装程序

最初直接运行官方安装程序时，在 Wine 下会弹出「Failed to unzip file. Please try again.」。

排查后发现，安装程序会先把内含的 `app.7z` 与 `7z.exe` 解压到 `%TEMP%`，再调用 `7z.exe` 执行解压。但在同一个 prefix 中手动运行同一支 `7z.exe` 解压同一个文件完全正常，压缩包本身也没有损坏，失败的是安装程序外层自己的流程。

既然安装包 `.exe` 本身就是 7z 容器（`7z l PetitPlanet_install_*.exe` 可直接列出内容），`petitplanet.sh install` 便改为直接从 Linux 端解压到 `C:\Program Files\HoYoPlay`，从版本文件夹拷贝一份 `launcher.exe` 到根目录，并写入 HoYoPlay 识别自身位置所需的注册表 `HKLM\...\Uninstall\HYP_1_0_global\InstallPath`。安装结果与官方安装程序一致，后续仍由 `HYUpdater` 自动更新。

### 为什么用符号链接将游戏放到另一块硬盘

我的系统盘空间不足，原本打算把游戏装到 `/mnt/data`（一块 ext4 格式的 2 TB 机械硬盘）。最初先在 Wine 里挂载了 `G:` 盘，但点击 HoYoPlay 的 **自定义安装路径（Custom installation path）** 时，Wine 弹出的文件对话框只能选择「文件」，无法选择空文件夹。

因此改为直接把 HoYoPlay 默认的游戏目录做成符号链接：

```
C:\Program Files\HoYoPlay\games → /mnt/data/Games/PetitPlanet
```

Wine 会直接沿着链接解析路径，HoYoPlay 的空间检查随即正确读到 1.39 TB 可用空间。`petitplanet.sh` 同时会把该目录加入 `PRESSURE_VESSEL_FILESYSTEMS_RW` 确保容器可读写，每次启动也会检查链接是否存在，丢失时自动补回。

游戏硬盘请使用 Linux 原生文件系统（ext4、btrfs、xfs），NTFS 与 exFAT 在 Proton 下常因大小写与权限问题出错。机械硬盘（HDD）可以正常游玩，只是加载与切换场景会比 SSD 慢一些。

### 为什么默认启用原生 Wayland

在 Proton 默认的 XWayland 模式下，游戏本身能正常游玩，但过场动画结束后画面几乎每次都会冻结，必须切换到其他 workspace 再切回来才会恢复。

我用 `tools/freeze-recorder.sh` 在后台记录，并搭配 `petitplanet.sh trace` 追踪 Wine 内部事件，抓到一次很明确的记录：在卡住的 15 秒内，游戏没有崩溃、窗口也没有失去焦点，但 **GPU 使用率直接掉到 0%**，画面停在最后一帧；切换 workspace 再切回的瞬间（窗口隐藏后重新显示），GPU 使用率立刻跳回 37%。

问题出在 DXVK 的 swapchain 通过 XWayland 输出画面的这一段（测试机为 NVIDIA 驱动）。改用原生 Wayland（`PROTON_ENABLE_WAYLAND=1`）让 Wine 直接将画面交给 Hyprland 后，原本 30 秒内会卡住多次的情况完全消失，过场动画也能顺利通过。

Proton 默认仍维持 XWayland，是因为 winewayland 较新，部分功能需手动开启（例如输入法），少数启动器的窗口行为也还不完全一致；多数游戏走 XWayland 没有这个问题。但《星布谷地》在这个环境下刚好会触发 NVIDIA + XWayland 的冻结，因此这里改为默认启用 Wayland，若有需要可设置 `PETIT_WAYLAND=0` 切回。

两种模式在实测环境上的对照：

| 项目 | 原生 Wayland（默认） | XWayland（`PETIT_WAYLAND=0`） |
|---|---|---|
| 过场动画后画面冻结 | 未再发生 | 几乎每次发生，需切换 workspace 恢复 |
| 游戏内中文输入 | fcitx5 可直接使用（`WAYLANDDRV_IME=1`） | 需另外设置 XIM（未测试） |
| 输入法候选框 | 全屏不显示，窗口模式固定在左上角 | 未测试 |
| HoYoPlay 底部黑边 | 有，由第三步规则修正 | 无 |
| 右下角公告弹窗黑框 | 未确认 | 有 |

原生 Wayland 带来的两个副作用皆已处理：winewayland 的 `zwp_text_input_v3` 默认关闭，启动器会自动设置 `WAYLANDDRV_IME=1` 启用；HoYoPlay 底部多出的 30 px 未绘制标题栏黑边，则由第三步的窗口尺寸规则修正。

## 踩过的坑

| 症状 | 原因 | 解法 |
|---|---|---|
| 安装程序显示「Failed to unzip file」 | 官方安装程序在 Wine 下解压失败 | 改用 `petitplanet.sh install`（`setup.sh` 默认已采用此方式） |
| HoYoPlay 只绘制上半部、下半部全黑 | 窗口被平铺拉伸 | 加入[第三步](#第三步加入-hyprland-窗口规则hyprland-用户)的浮动规则，并重开 HoYoPlay（规则仅对新窗口生效） |
| HoYoPlay 底部多出一条黑边 | 原生 Wayland 下窗口比内容高 30 px | 加入[第三步](#第三步加入-hyprland-窗口规则hyprland-用户)的规则，并确认 `scale` 与屏幕缩放一致 |
| 过场动画结束后画面冻结，切 workspace 才恢复 | 游戏运行在 XWayland 上 | 运行 `petitplanet.sh info` 确认是否显示 `native`；若为 XWayland，请检查是否设了 `PETIT_WAYLAND=0` 或是否在 Wayland 会话外启动 |
| 看不到输入法候选框，或固定出现在左上角 | Hyprland 全屏不绘制 IME 弹窗；游戏未报告输入框坐标 | 无法从外部修正，详见[已知问题](#已知问题) |
| 游戏内打不出中文 | IME 集成未开启，或 fcitx5 未运行 | 确认 `petitplanet.sh info` 显示 `IME=1` 且 fcitx5 正在运行；XWayland 模式需另设 XIM |
| 右下角公告弹窗出现黑色外框 | XWayland 模式下 Wine 不支持逐像素透明 | 仅影响外观，点击右上角 ✕ 关闭即可 |
| 安装路径无法选择其他硬盘 | Wine 文件对话框无法选择空文件夹 | 保持默认路径即可，详见[为什么用符号链接将游戏放到另一块硬盘](#为什么用符号链接将游戏放到另一块硬盘) |
| 启动时出现 `warning: …games is a real directory` | 之前已用默认路径安装到 C 盘 | 将 `…/HoYoPlay/games` 内的文件搬移至 `PETIT_GAME_DIR`，删除空的 `games` 文件夹，重新启动即会自动重建链接 |
| 首次启动停滞很久没有画面 | umu 正在下载 Steam Linux Runtime | 等待下载完成，可查看 `logs/` 或终端输出 |
| 游戏或启动器卡住无法重新打开 | Wine 后台进程未结束 | 运行 `petitplanet.sh kill` 强制结束 |

若遇到画面冻结想自行记录调试，可运行 repo 内的记录脚本：

```bash
tools/freeze-recorder.sh          # 保持运行，复现问题后按 Ctrl+C 停止
```

此脚本需要 `socat` 与 `jq`，会将 Hyprland 事件以及每秒的窗口状态、CPU 与 NVIDIA GPU 使用率（`nvidia-smi`）写入 `~/Games/PetitPlanet/logs/freeze-*.log`。若要观察 Wine 端的焦点事件，请改用 `petitplanet.sh trace` 启动。

## 已知问题

目前有一个无法从外部修正的限制是 **输入法候选框**：游戏内可以正常输入中文，但全屏时看不到候选框，切换至窗口模式则会固定出现在游戏窗口左上角。

全屏看不到是因为在原生 Wayland 下，候选框由 fcitx5 以弹出窗口绘制，而 Hyprland 在窗口全屏时不会绘制输入法弹窗（[Hyprland #5399](https://github.com/hyprwm/Hyprland/issues/5399)）。我曾测试将窗口改为「Hyprland 视为最大化、游戏以为是全屏」，候选框确实会出现，但游戏画面会被裁切掉一部分，最后还是改回真正的全屏。

窗口模式固定在左上角则是游戏本身的问题。开启 `PROTON_LOG=+imm` 记录打字过程后，可以看到 26 次组字更新，但游戏从未调用 `ImmSetCompositionWindow` 或 `ImmSetCandidateWindow` 报告输入框位置，Wine 没有坐标可转交给输入法，候选框只能落在 `(0, 0)`。

目前的实际用法是全屏下直接盲打、以空格键或数字键选字，需要确认生僻字时再暂时切换到窗口模式。

## 实测结果

测试环境：**Arch Linux（Omarchy）+ Hyprland 0.57（Wayland）+ RTX 3070（NVIDIA 620.73）+ 2560×1440（缩放 1.25）+ GE-Proton11-16 + umu-launcher 1.4.4 + HoYoPlay 1.20.1.392 + fcitx5**。

已于实机确认正常的项目包含：Linux 端解压安装 HoYoPlay、启动器界面／公告／网络连接、将游戏下载至另一块硬盘、游戏启动／登录／游玩、原生 Wayland 下过场动画不再冻结、游戏内以 fcitx5 输入中文，以及通过 Hyprland 规则消除 HoYoPlay 底部黑边。

目前唯一未解的瑕疵为上述输入法候选框显示问题。

## 卸载

先结束后台进程，再删除环境与游戏文件夹（删除游戏目录前请务必确认路径）：

```bash
~/Games/PetitPlanet/petitplanet.sh kill
rm -rf ~/Games/PetitPlanet                 # 环境文件夹
rm -rf /mnt/data/Games/PetitPlanet         # 游戏本体（请先确认路径！）
rm -f ~/.local/share/applications/petitplanet.desktop \
      ~/.local/share/icons/hicolor/256x256/apps/petitplanet.png
# Hyprland 用户请一并删除 ~/.config/hypr/petitplanet.lua 与 hyprland.lua 中的 require 行
```

`~/.local/share/umu` 由所有 umu 游戏共用，确认没有其他 umu 游戏时再删除。

## 免责声明

本项目与 miHoYo / HoYoverse / COGNOSPHERE 无关，仅提供在 Linux 上运行官方 Windows 客户端的设置脚本，不包含亦不修改任何游戏文件。在非官方支持的平台上游玩，帐号风险请自行评估。

## 授权

本 repo 中的脚本与文档采用 [MIT](LICENSE) 授权发布，未引用第三方代码。

以下组件均不包含于本 repo 内，由 `setup.sh` 自官方来源下载或由用户自行准备，各自依原始授权条款使用：

- [umu-launcher](https://github.com/Open-Wine-Components/umu-launcher)（GPL-3.0）
- [GE-Proton](https://github.com/GloriousEggroll/proton-ge-custom)（各组件依其授权）
- Steam Linux Runtime（由 umu 下载）
- HoYoPlay 与《星布谷地》游戏本体（米哈游专有软件）

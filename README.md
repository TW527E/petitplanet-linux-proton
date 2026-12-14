**简体中文** · [繁體中文](README.zh-TW.md) · [English](README.en.md) · [日本語](README.ja.md)

# 在 Linux 上用 Proton 游玩《星布谷地》（Petit Planet）

> [!NOTE]
> - 仅适用于 **Linux**。Steam 为可选项，想用手柄可参考[通过 Steam 输入使用手柄](#通过-steam-输入使用手柄)；Windows 直接安装官方版本即可。
> - 与米哈游无关，本 repo 不包含任何游戏文件。
> - 目前仅在 **Arch Linux（Omarchy）+ Hyprland（Wayland）+ NVIDIA RTX 3070** 实测，GNOME／KDE 与 AMD／Intel 显卡未测试；`hypr/petitplanet.lua` 仅适用于 Hyprland。

用 **umu-launcher + 固定版本 GE-Proton** 运行 HoYoPlay 与《星布谷地》，可以独立启动，也可以从 Steam 库启动。运行环境与游戏本体默认统一放在 `~/Games/PetitPlanet`，默认开启原生 Wayland（避开 NVIDIA + XWayland 过场动画冻结）并支持 fcitx5 中文输入。

## 快速开始

<details>
<summary>懒得自己装？把这段提示词贴给 AI 代理（Claude Code、Codex 等）</summary>

AI 代理需要能在你的电脑上执行命令。官方安装包请先自己从官网下载，代理只负责后面的步骤：

```text
请按照 https://github.com/TW527E/petitplanet-linux-proton 的 README，在这台 Linux 电脑上帮我安装《星布谷地》的 Proton 环境。

1. 先读完 README，确认系统是 x86_64、有 Vulkan 驱动，家目录所在硬盘至少有 1.5 GB、游戏目录至少有 50 GB 空间。
2. 按 README 安装依赖。需要 sudo 的命令先列出来，等我同意再执行。
3. 把 repo clone 到 ~/Projects/petitplanet-linux-proton。
4. 在 ~/Downloads 找 PetitPlanet_install_*.exe。找不到就停下来问我，不要从其他来源下载。
5. 问我游戏要不要放在其他硬盘（--game-dir），再以普通用户运行 setup.sh，绝对不要用 sudo 运行 setup.sh。
6. 如果我用 Hyprland，按 README 第 3 步加入窗口规则，scale 读取 hyprctl monitors 的值，改完运行 hyprctl reload && hyprctl configerrors。
7. 运行 ~/Games/PetitPlanet/petitplanet.sh info 确认环境，最后告诉我运行过哪些命令、哪些用了 sudo，以及接下来要在 HoYoPlay 里点什么。
```

</details>

### 1. 准备依赖、安装包与 repo

需要 x86_64 Linux + Vulkan 驱动，预留约 1.5 GB（环境）+ 50 GB（游戏）空间。可选装 `pigz` 加速解压、`imagemagick` 生成菜单图标：

```bash
# Arch / Omarchy
sudo pacman -S --needed curl tar 7zip python imagemagick pigz
```

先从《星布谷地》官网下载 Windows 安装包（如 `PetitPlanet_install_ua_xxxxxxxx.exe`）放到 `~/Downloads`，然后 clone 本 repo：

```bash
git clone https://github.com/TW527E/petitplanet-linux-proton.git ~/Projects/petitplanet-linux-proton
cd ~/Projects/petitplanet-linux-proton
```

### 2. 运行 `setup.sh`

以**普通用户**运行（**不要加 `sudo`**，否则 `$HOME` 会变成 `/root` 导致装到 `/root/Games/PetitPlanet`；脚本会默认提示并中止，确实需要以 root 运行才需传 `--allow-root`）：

```bash
./setup.sh --installer ~/Downloads/PetitPlanet_install_ua_xxxxxxxx.exe
```

默认会将环境与游戏本体统一放在 `~/Games/PetitPlanet`。首次运行时 umu 会下载约 300 MB 的 Steam Linux Runtime，等待几分钟即可。

<details>
<summary>可选：将游戏本体放到另一块硬盘（<code>--game-dir</code>）或其他参数</summary>

若想把数十 GB 游戏本体改放到其他 Linux 分区（ext4 / btrfs / xfs；不要用 NTFS / exFAT），先确认硬盘已挂载且当前用户可写——若挂载点属 root，先授权再以**普通用户**运行 `setup.sh`：

```bash
sudo mkdir -p /path/to/your/drive/PetitPlanet
sudo chown "$USER:$USER" /path/to/your/drive/PetitPlanet

./setup.sh --installer ~/Downloads/PetitPlanet_install_ua_xxxxxxxx.exe \
           --game-dir /path/to/your/drive/PetitPlanet
```

其他参数：`--home <dir>`（默认 `~/Games/PetitPlanet`）、`--proton <tag>`（默认 `GE-Proton11-16`）、`--no-desktop`、`--no-install`、`--allow-root`。

</details>

### 3. 加入 Hyprland 窗口规则（仅 Hyprland 需要）

HoYoPlay 是固定 1280×720 的 CEF 窗口，平铺会被拉黑，原生 Wayland 下底部还会多出 30 px 黑边。拷贝规则后**先修改 `petitplanet.lua` 开头的 `scale`**（对应 `hyprctl monitors` 的缩放，未缩放填 `1`）：

```bash
cp hypr/petitplanet.lua ~/.config/hypr/petitplanet.lua
echo 'require("hypr.petitplanet")' >> ~/.config/hypr/hyprland.lua
# 修改 ~/.config/hypr/petitplanet.lua 的 scale 后再重载
hyprctl reload && hyprctl configerrors
```

旧版 `hyprland.conf` 大致对应 `windowrule = float, center, class:^(hyp\.exe|steam_app_[0-9]+)$, title:^(Dialog - )?HoYoPlay$` 与 `windowrule = size 1024 576, class:^(hyp\.exe|steam_app_[0-9]+)$, title:^(HoYoPlay)$`（按屏幕缩放调整尺寸）。

### 4. 启动并下载游戏

从应用程序菜单点击「星布谷地」，或运行：

```bash
~/Games/PetitPlanet/petitplanet.sh
```

点击 **获取游戏（Get Game）**，**保持默认路径**（`C:\Program Files\HoYoPlay\games\Petit Planet Game`）不要改动——该目录已自动符号链接到游戏目录（默认 `~/Games/PetitPlanet/games` 或你指定的 `--game-dir`），剩余空间也会按实际硬盘显示。下载完成后点 **开始游戏（Start Game）** 即可。

> 启动日志出现反作弊驱动 `initDriver Failed` 属 Wine 正常现象（原神亦同），不影响游玩。

## 通过 Steam 输入使用手柄

Steam 输入（Steam Input）可以把手柄操作映射到键盘和鼠标。从 Steam 启动时仍沿用原来的 GE-Proton、prefix 和游戏文件，更新由 HoYoPlay 处理。

> [!IMPORTANT]
> - **从 Steam 启动时，游戏会改用 XWayland，而不是原生 Wayland。** Steam 只有在看到游戏窗口获得焦点时才会套用快捷方式的手柄布局，但它看不到原生 Wayland 窗口。在原生 Wayland 下，手柄会一直停留在桌面布局，在游戏里没有反应。`petitplanet.sh` 会自动检测是否从 Steam 启动并切换。
> - 部分 NVIDIA 环境可能会再次遇到过场动画后冻结，切换一下 workspace 即可恢复。如果仍想强制使用原生 Wayland，可在启动选项填入 `PETIT_WAYLAND=1 %command%`，但手柄在游戏中就会失效。

如果已安装旧版，先运行 `~/Games/PetitPlanet/petitplanet.sh update` 更新启动脚本。Hyprland 用户请同步复制第 3 步的新窗口规则，保留自己的 `scale` 设置。

1. 完全退出 HoYoPlay（包括系统托盘），连接手柄。在 Steam 的「游戏」菜单中选择「添加非 Steam 游戏到我的库」。
2. 浏览并选择安装后的 `~/Games/PetitPlanet/petitplanet.sh`，点击「添加所选程序」。看不到隐藏文件夹时，可以直接输入路径。
3. 在新出现的快捷方式上点右键，打开「属性」。将名称改为 `Petit Planet`，启动选项留空。请勿强制使用 Steam Play 兼容性工具，脚本已负责启动 Proton。Steam 输入不需要 Steam 界面（Overlay）。
4. 在「控制器」中启用 Steam 输入。在控制器布局中打开「模板」，选择「键盘（WASD）和鼠标」，再按习惯调整按键。搜索游戏名称时列出的只是挂着快捷方式名称的同一批内置模板。
5. 从 Steam 点击「开始游戏」，再在 HoYoPlay 中点击「开始游戏」。退出游戏后如果 Steam 仍显示运行中，请一并退出系统托盘中的 HoYoPlay。

之后要调整布局，可以点游戏库页面上的手柄图标。它会打开独立窗口，游戏运行中也能修改。

## 日常使用与快速更新

```bash
P=~/Games/PetitPlanet/petitplanet.sh
$P                    # 启动 HoYoPlay
$P update             # 一键拉取 repo 更新并同步启动器与锁定版本（不影响已下载游戏）
$P info               # 查看路径、版本与 Wayland/IME 状态
$P kill               # 结束此 prefix 内所有进程（卡住时用）
$P install [exe]      # 重新安装／修复 HoYoPlay
$P run <exe>          # 在同一 prefix 运行其他 exe
$P tricks <verb>      # 安装 winetricks 组件
$P trace              # 记录 Wine 焦点／窗口日志并启动
```

- **快速更新 repo**：直接运行 `~/Games/PetitPlanet/petitplanet.sh update`（或在 repo 目录运行 `git pull && ./setup.sh --update`）。更新会自动保留已设置的 `PETIT_GAME_DIR`，未更换 runtime 版本时不到 1 秒即可完成。
- **临时环境变量**：`PETIT_WAYLAND=0` 切回 XWayland、`WAYLANDDRV_IME=0` 关闭输入法集成、`UMU_LOG=debug` / `PROTON_LOG=1` 输出调试日志到 `logs/`；`PETIT_GAME_DIR` / `PETIT_PROTON` 可临时覆盖 `petitplanet.env`。

## 目录结构

```text
~/Games/PetitPlanet/              ← PETIT_HOME（默认统一存放于此）
├── petitplanet.sh                ← 启动器
├── petitplanet.env               ← 路径与版本设置（可手动编辑）
├── installer/HoYoPlay_install.exe
├── runtime/
│   ├── umu/umu-run               ← 固定版本 umu-launcher
│   └── GE-Proton11-16-x86_64/    ← 固定版本 GE-Proton
├── prefix/                       ← 专属 Wine prefix
│   └── drive_c/Program Files/HoYoPlay/
│       └── games → ~/Games/PetitPlanet/games
├── games/                        ← PETIT_GAME_DIR（可用 --game-dir 改到其他硬盘）
└── logs/                         ← Proton 日志
```

外部仅共用 `~/.local/share/umu/steamrt4`（约 300 MB，Steam Linux Runtime）。

## 常见问题

| 症状 | 原因 | 解决方式 |
|---|---|---|
| 安装提示 `Failed to unzip file` | 官方安装程序在 Wine 下解压失败 | 使用 `petitplanet.sh install`（`setup.sh` 默认已采用） |
| HoYoPlay 只画上半部／底部多黑边 | 窗口被平铺，或 Wayland 下多出 30 px 标题栏区 | 加入第 3 步 Hyprland 规则、确认 `scale` 并重开 HoYoPlay |
| 点击「开始游戏」几秒后闪退，崩溃日志显示 `GetGfxDevicePtr() returns nullptr` | 由 `umu.exe` 启动时，保护模块（`mhypbase.dll`）会崩溃 | 运行 `petitplanet.sh update` 更新启动脚本（已设置 `UMU_USE_STEAM=1`） |
| 过场动画结束后画面冻结，切 workspace 恢复 | 跑在 XWayland 下 | 运行 `petitplanet.sh info` 确认显示 `native`（未设 `PETIT_WAYLAND=0` 且在 Wayland 会话中）。从 Steam 启动时会刻意改用 XWayland，见[通过 Steam 输入使用手柄](#通过-steam-输入使用手柄) |
| 游戏内打不出中文 | IME 未开启或 fcitx5 未运行 | 确认 `petitplanet.sh info` 显示 `IME=1` 且 fcitx5 运行中 |
| 看不到输入法候选框，或固定在左上角 | Hyprland 全屏不绘 IME 弹窗；游戏不报告光标坐标 | 见下方[已知限制](#已知限制) |
| 安装路径选不到其他硬盘 | Wine 对话框无法选空文件夹 | 保持默认路径，用 `setup.sh --game-dir` 符号链接即可 |
| 提示 `warning: …games is a real directory` | 之前直接装进 C 盘 | 把 `…/HoYoPlay/games` 内容移到 `PETIT_GAME_DIR`，删掉空目录后重启 |
| 首次启动很久没窗口 | umu 正在下载 Steam Linux Runtime | 等待下载完成，或查看终端／`logs/` |
| 卡住打不开 | Wine 后台进程残留 | 运行 `petitplanet.sh kill` |

排查冻结可用 `tools/freeze-recorder.sh`（需 `socat` 与 `jq`，记录 Hyprland 事件与每秒 GPU 使用率到 `logs/freeze-*.log`）或 `petitplanet.sh trace`。

## 已知限制

**输入法候选框**：游戏内可正常用 fcitx5 输入中文，但全屏下看不到候选框（Hyprland 全屏不绘制 IME 弹窗，[Hyprland #5399](https://github.com/hyprwm/Hyprland/issues/5399)），窗口模式下则会固定在左上角（`PROTON_LOG=+imm` 确认游戏未调用 `ImmSetCompositionWindow` / `ImmSetCandidateWindow` 报告坐标）。目前建议全屏盲打选字，遇生僻字再切窗口模式确认。

## 设计笔记

- **umu-launcher + 固定版本 GE-Proton**：无需启动 Steam 即可跑在 Steam Linux Runtime（pressure-vessel）中，避免 Arch 滚动更新破坏系统 Wine，也不污染 Steam compatdata。版本均锁定并校验 checksum；升级时跑 `setup.sh --proton <tag>` 即可，旧版本留在 `runtime/` 方便随时回退。
- **Linux 端直接 7z 解压安装**：官方安装程序在 Wine 下外层流程会报 `Failed to unzip file`，但其 `.exe` 本身是标准 7z 容器，由 Linux 端解压到 `C:\Program Files\HoYoPlay` 并写入 `HYP_1_0_global\InstallPath` 注册表即可，后续仍由 `HYUpdater` 自动更新。
- **符号链接换盘**：Wine 文件对话框无法选空目录，直接将 `C:\Program Files\HoYoPlay\games` 链接到 `PETIT_GAME_DIR` 并加入 `PRESSURE_VESSEL_FILESYSTEMS_RW`，HoYoPlay 即可正确识别目标盘剩余空间。
- **默认启用原生 Wayland**：实测 NVIDIA + XWayland 下过场动画结束后会频繁卡住（GPU 使用率直接掉到 0%，切 workspace 才跳回 37%），改用 `PROTON_ENABLE_WAYLAND=1` 后完全消失；同时自动启用 `WAYLANDDRV_IME=1`。

| 项目 | 原生 Wayland（默认） | XWayland（`PETIT_WAYLAND=0`） |
|---|---|---|
| 过场动画后冻结 | 未再发生 | 几乎每次发生，需切 workspace 恢复 |
| 游戏内中文输入 | fcitx5 开箱可用（`WAYLANDDRV_IME=1`） | 需另设 XIM（未测） |
| HoYoPlay 底部黑边 | 有（第 3 步规则修正） | 无 |

## 实测环境与卸载

**实测环境**：Arch Linux（Omarchy）· Hyprland 0.57（Wayland）· RTX 3070（NVIDIA 620.73）· 2560×1440（1.25×）· GE-Proton11-16 · umu-launcher 1.4.4 · HoYoPlay 1.20.1.392 · fcitx5。

**卸载**（删除前请确认路径）：

```bash
~/Games/PetitPlanet/petitplanet.sh kill
rm -rf ~/Games/PetitPlanet                  # 环境与默认游戏目录
# 若安装时用 --game-dir 指定了其他硬盘，请另行删除该目录
rm -f ~/.local/share/applications/petitplanet.desktop \
      ~/.local/share/icons/hicolor/256x256/apps/petitplanet.png
# Hyprland 用户一并移除 ~/.config/hypr/petitplanet.lua 与 hyprland.lua 中的 require 行
```

`~/.local/share/umu` 由所有 umu 游戏共用，确认不再需要时再删。

## 免责声明与授权

本项目与 miHoYo / HoYoverse / COGNOSPHERE 无关，仅提供运行官方 Windows 客户端的脚本，不包含亦不修改任何游戏文件；非官方平台游玩的帐号风险请自行评估。本 repo 脚本与文档以 [MIT](LICENSE) 授权发布；[umu-launcher](https://github.com/Open-Wine-Components/umu-launcher)（GPL-3.0）、[GE-Proton](https://github.com/GloriousEggroll/proton-ge-custom)、Steam Linux Runtime 及 HoYoPlay／游戏本体均由官方来源下载，各自依原授权条款使用。

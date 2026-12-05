**简体中文** · [繁體中文](README.zh-TW.md) · [English](README.en.md) · [日本語](README.ja.md)

# 在 Linux 上用 Proton 游玩《星布谷地》（Petit Planet）

> [!NOTE]
> 这是给 **Linux** 用的，不需要也不经过 Steam。在 Windows 上直接用官方安装程序就好。
> 本项目不是米哈游官方的东西，也不包含任何游戏文件。
> 测试环境是 Hyprland（Wayland）+ NVIDIA 显卡。其他桌面环境（GNOME、KDE 等）和 AMD／Intel 显卡没有测试过；`hypr/petitplanet.lua` 只有 Hyprland 用得到。

用 umu-launcher + GE-Proton，在 Steam 之外跑米哈游的 HoYoPlay 启动器与《星布谷地》。

- Proton、umu 与 Wine prefix 全放在同一个文件夹（默认 `~/Games/PetitPlanet`），不依赖 Steam 客户端，也不和其他游戏共用 prefix。
- umu 与 GE-Proton 锁定版本并验证 checksum，系统或 Steam 更新不会改到它们。
- 游戏可以放在另一块硬盘：HoYoPlay 默认的安装路径会链接到你指定的目录。
- 启动器和游戏照常由 HoYoPlay 自己更新。
- 默认走原生 Wayland（winewayland），避开 NVIDIA + XWayland 在过场动画后画面卡住的问题，中文输入法（fcitx5）也能用。

> 目前状态：HoYoPlay、游戏下载、游戏本体、过场动画、中文输入都已实机确认。详见〈[测试状态](#测试状态)〉。

## 目录结构

```
~/Games/PetitPlanet/              ← PETIT_HOME（setup.sh 创建）
├── petitplanet.sh                ← 启动器（从本 repo 拷贝）
├── petitplanet.env               ← 路径设置（游戏目录、Proton 版本）
├── installer/HoYoPlay_install.exe
├── runtime/
│   ├── umu/umu-run               ← umu-launcher zipapp（固定版本）
│   └── GE-Proton11-16-x86_64/    ← GE-Proton（固定版本）
├── prefix/                       ← 专属 Wine prefix（drive_c 在这里）
│   └── drive_c/Program Files/HoYoPlay/
│       └── games → /mnt/data/Games/PetitPlanet   ← 链接到游戏硬盘
└── logs/                         ← Proton 日志文件

/mnt/data/Games/PetitPlanet/      ← PETIT_GAME_DIR（游戏本体，数十 GB）
```

唯一放在外面的是 umu 自动下载的 Steam Linux Runtime 容器（`~/.local/share/umu/steamrt4`，约 300 MB），所有 umu 游戏共用。

### Repo 内容

| 文件 | 用途 |
|---|---|
| `setup.sh` | 一次建好整个环境 |
| `petitplanet.sh` | 启动器（setup.sh 会拷贝到环境文件夹） |
| `hypr/petitplanet.lua` | Hyprland 窗口规则 |
| `applications/petitplanet.desktop` | 应用程序菜单项目范本 |
| `tools/freeze-recorder.sh` | 调试用：记录画面卡住前后的窗口与 GPU 状态 |

## 需求

| 项目 | 说明 |
|---|---|
| 系统 | x86_64 Linux，有 Vulkan 驱动（NVIDIA 专有驱动 / Mesa 都可以） |
| 套件 | `curl`、`tar`、`7z`（`7zip` 或 `p7zip`）、`python3`；选用：`imagemagick`（产生菜单图标） |
| 空间 | 环境约 1.5 GB；游戏本体另计（请预留 50 GB 以上） |
| 安装包 | 从官网下载的 `PetitPlanet_install_*.exe` |
| 中文输入（选用） | 支持 `text-input-v3` 的 Wayland 合成器 + fcitx5 或 ibus |

Arch / Omarchy：

```bash
sudo pacman -S --needed curl tar 7zip python imagemagick
```

## 安装步骤

### 1. 取得 repo 与官方安装包

```bash
git clone https://github.com/TW527E/petitplanet-linux-proton.git ~/Projects/petitplanet-linux-proton
cd ~/Projects/petitplanet-linux-proton
```

到《星布谷地》官网下载 Windows 版安装包（文件名类似 `PetitPlanet_install_ua_xxxxxxxx.exe`）。

### 2. 运行 setup.sh

```bash
./setup.sh --installer ~/Downloads/PetitPlanet_install_ua_xxxxxxxx.exe \
           --game-dir /mnt/data/Games/PetitPlanet
```

| 参数 | 默认值 | 用途 |
|---|---|---|
| `--installer` | （第一次必填） | 官方安装包路径 |
| `--home` | `~/Games/PetitPlanet` | 环境放在哪里 |
| `--game-dir` | `<home>/games` | 游戏本体放在哪里（可以是另一块硬盘） |
| `--proton` | `GE-Proton11-16` | 换其他 GE-Proton 版本 |
| `--no-desktop` | | 不创建应用程序菜单项目 |
| `--no-install` | | 只准备 runtime，不安装 HoYoPlay |

它会依序：

1. 下载 umu-launcher zipapp 并验证 sha256。
2. 下载 GE-Proton 并用官方 `.sha512sum` 验证。
3. 把 `petitplanet.sh` 拷贝到环境文件夹，写入 `petitplanet.env`。
4. 创建 prefix，从 Linux 端把安装包解开到 `C:\Program Files\HoYoPlay`（原因见〈[为什么不直接跑官方安装程序](#为什么不直接跑官方安装程序)〉）。
5. 把 HoYoPlay 的 `games` 文件夹链接到 `--game-dir`。
6. 创建应用程序菜单项目「星布谷地」与图标。

第一次运行时，umu 会下载 Steam Linux Runtime，需要几分钟。

### 3.（Hyprland 用户）加入窗口规则

```bash
cp hypr/petitplanet.lua ~/.config/hypr/petitplanet.lua
echo 'require("hypr.petitplanet")' >> ~/.config/hypr/hyprland.lua
hyprctl reload && hyprctl configerrors
```

规则做两件事：

- 让 HoYoPlay 浮动并置中。HoYoPlay 是固定大小的 CEF 窗口，被平铺时只会画上半部，其余全黑。
- 把主窗口固定成内容的大小。在原生 Wayland 下，HoYoPlay 的窗口会比内容高 30 px（它从不绘制的标题列），底部多出一条黑边。

**请先改文件开头的 `scale`**，设成 HoYoPlay 所在屏幕的缩放比例（`hyprctl monitors` 里的 `scale`）。HoYoPlay 的内容固定是 1280×720 实体像素，规则会换算成 `1280/scale × 720/scale` 的逻辑尺寸。缩放 1.0 的屏幕就填 `1`。

> 规则用的是 Hyprland 的 Lua 设置格式（Omarchy 目前的格式）。如果你用旧的 `hyprland.conf`，等效写法大致是
> `windowrule = float, center, class:^(hyp\.exe)$` 和 `windowrule = size 1024 576, class:^(hyp\.exe)$, title:^(HoYoPlay)$`（语法依版本可能不同，请对照 Hyprland wiki）。

### 4. 启动 HoYoPlay、下载游戏

```bash
~/Games/PetitPlanet/petitplanet.sh
```

或从应用程序菜单点「星布谷地」。

1. 点击 **Get Game**，自行阅读并同意使用条款。
2. **安装路径保持默认**（`C:\Program Files\HoYoPlay\games\Petit Planet Game`），不要改。这个路径已经链接到 `--game-dir`，空间检查也会显示那块硬盘的容量。
3. 点击 **Start Installation**，等下载完成。

> 不要在 Wine 的文件选择器里选别的盘。那个对话框要的是「文件」，选不了空文件夹，而且绕过链接反而会让游戏装回 C 盘。

### 5. 开始游戏

下载完成后，在 HoYoPlay 点击 **Start Game**。

启动时日志文件里会出现反作弊内核驱动 `initDriver Failed` 之类的消息，这是 Wine 加载不了 Windows 内核驱动的正常现象，游戏照样能玩。

## 日常使用

```bash
P=~/Games/PetitPlanet/petitplanet.sh
$P                 # 启动 HoYoPlay
$P info            # 显示路径、版本与 Wayland 模式
$P kill            # 强制结束这个 prefix 的所有进程（卡住时用）
$P run some.exe    # 在同一个 prefix 运行其他 exe
$P tricks vcrun2022  # 在这个 prefix 装 winetricks 组件
$P install         # 重新安装／修复 HoYoPlay（不影响已下载的游戏）
$P trace           # 启动 HoYoPlay，并记录 Wine 的焦点与窗口事件
```

### 环境变量

| 变量 | 默认 | 用途 |
|---|---|---|
| `PETIT_WAYLAND` | `1` | `0` 改回 XWayland |
| `WAYLANDDRV_IME` | `1`（原生 Wayland 时） | `0` 关掉输入法集成 |
| `PETIT_GAME_DIR` | 来自 `petitplanet.env` | 游戏目录 |
| `PETIT_PROTON` | 来自 `petitplanet.env` | 使用哪一份 Proton |

调试时加上 `UMU_LOG=debug` 或 `PROTON_LOG=1`，日志文件会写进 `~/Games/PetitPlanet/logs/`。

## 原理与设计决策

### 为什么用 umu-launcher？

[umu-launcher](https://github.com/Open-Wine-Components/umu-launcher) 会让 Proton 跑在 Steam Linux Runtime 容器（pressure-vessel）里，环境和在 Steam 上跑几乎一样，但不需要开 Steam，prefix 和 Proton 版本也都由我们自己指定。这比直接用系统 Wine 稳定（系统 Wine 随滚动更新变动），也比把游戏加成 Steam 非 Steam 游戏干净（不会混进 Steam 的 compatdata）。

### 为什么用 GE-Proton，且固定版本？

GE-Proton 包含额外的游戏修正与媒体编解码器，umu 也预期搭配它（`umu-run winetricks` 需要 GE-Proton 或 UMU-Proton）。固定版本是为了让能用的组合维持不变。要升级时用 `--proton` 指定新版本，旧版本仍留在 `runtime/` 可以切回去（改 `petitplanet.env` 的 `PETIT_PROTON`）。

### 为什么不直接跑官方安装程序？

官方安装程序在 Wine 下会跳出「Failed to unzip file. Please try again.」。追查结果：

- 安装程序把内含的 `app.7z` 和 `7z.exe` 解到 `%TEMP%`，再调用 7z 解压。
- 在同一个 prefix 里手动运行同一支 `7z.exe` 解同一个文件是成功的，压缩档本身也完好。
- 所以失败的是安装程序自己包在外面的那层逻辑，不是数据或解压工具。

既然安装包本身就是一个 7z 容器（`7z l PetitPlanet_install_*.exe` 可以直接列出内容），这里直接在 Linux 端解开，放到它原本会去的位置 `C:\Program Files\HoYoPlay`，再补上：

- 根目录的 `launcher.exe`（从版本文件夹拷贝一份，和官方安装结果一致）。
- 注册表 `HKLM\...\Uninstall\HYP_1_0_global\InstallPath`，HoYoPlay 靠它找到自己。

安装完之后的 HoYoPlay 和官方安装的完全相同，之后也照常由 `HYUpdater` 自行更新。

### 为什么用链接把游戏放到另一块硬盘？

HoYoPlay 的「选择安装路径」会打开 Wine 的文件对话框，它要的是文件，选不了空文件夹。所以这里让默认路径本身就在目标硬盘上：

```
C:\Program Files\HoYoPlay\games  →  /mnt/data/Games/PetitPlanet
```

Wine 会跟着链接走，所以剩余空间检查显示的是目标硬盘的容量。另外 `petitplanet.sh` 把这个目录加进 `PRESSURE_VESSEL_FILESYSTEMS_RW`，确保容器内一定能读写，并且每次启动都会检查链接，不见了就补回。

> 游戏硬盘请用 Linux 原生文件系统（ext4、btrfs、xfs）。NTFS／exFAT 有大小写与权限问题，Proton 游戏常因此出错。
> 传统硬盘（HDD）可以用，但读取和场景切换会比 SSD 慢。

### 为什么默认用原生 Wayland？

在 XWayland（Proton 的默认）下，游戏常在过场动画结束后画面冻结，切到别的 workspace 再切回来才恢复。用 `tools/freeze-recorder.sh` 记录冻结前后的状态：

- 游戏进程还在跑，但 GPU 使用率掉到 0%，画面停在最后一格。
- 这段时间窗口没有任何焦点或状态变化，不是游戏失去焦点后自己暂停。
- 切 workspace 会让窗口被隐藏再显示，XWayland 重建了呈现路径，画面就恢复了。

所以卡住的是 DXVK 的 swapchain 通过 XWayland 送画面的那一段，测试机用的是 NVIDIA 驱动。改用 winewayland（`PROTON_ENABLE_WAYLAND=1`）后，Wine 直接把画面交给 Wayland 合成器，不经过 XWayland，这个问题就没再发生。

Proton 默认不用 Wayland，是因为 winewayland 还比较新，有些功能要另外打开（例如输入法），部分游戏和启动器的窗口行为也还不完全一致。多数游戏在 XWayland 下没有这个问题，所以 Proton 保守地维持 XWayland。这个游戏刚好踩到 NVIDIA + XWayland 的问题，所以这里反过来默认 Wayland，需要时用 `PETIT_WAYLAND=0` 切回去。

两种模式实际用起来的差别：

| | 原生 Wayland（默认） | XWayland（`PETIT_WAYLAND=0`） |
|---|---|---|
| 过场动画后画面冻结 | 没再发生 | 常发生，切 workspace 才恢复 |
| 中文输入 | fcitx5／ibus 可以直接用（`WAYLANDDRV_IME=1`） | 要另外设置 XIM（没测试） |
| 输入法候选框 | 全屏幕看不到，窗口模式在左上角 | 没测试 |
| HoYoPlay 底部黑边 | 有，用〈步骤 3〉的规则修正 | 没有 |
| 公告弹窗黑框 | 没确认 | 有 |

开了原生 Wayland 之后，有两个副作用要处理：

- 输入法：winewayland 的输入法支持（`zwp_text_input_v3`）默认关闭，启动器会设 `WAYLANDDRV_IME=1` 打开，fcitx5 / ibus 就能在游戏内输入中文。
- HoYoPlay 底部黑边：窗口比内容高 30 px，由〈步骤 3〉的尺寸规则修正。

## 疑难排解

| 症状 | 原因 | 解法 |
|---|---|---|
| 安装程序显示「Failed to unzip file」 | 官方安装程序在 Wine 下解压失败 | 改用 `petitplanet.sh install`（setup.sh 默认就是这样做） |
| HoYoPlay 只画上半部、下半部全黑 | 窗口被平铺了 | 加上〈步骤 3〉的浮动规则，然后重开 HoYoPlay（规则只对新窗口生效） |
| HoYoPlay 底部有一条黑边 | 原生 Wayland 下窗口比内容高 30 px | 加上〈步骤 3〉的规则，并确认 `scale` 和屏幕缩放一致 |
| 过场动画结束后画面卡住，切 workspace 才恢复 | 跑在 XWayland 上 | 确认 `petitplanet.sh info` 显示 `Wayland native`；显示 XWayland 的话，检查是否设了 `PETIT_WAYLAND=0`，或是否在 Wayland 会话之外启动 |
| 看不到输入法候选框，或候选框在左上角 | Hyprland 全屏幕不画输入法弹窗；游戏没有报告输入框位置 | 修不了，见〈[已知限制](#已知限制)〉 |
| 游戏里打不出中文 | 输入法集成没开，或输入法没在运行 | 确认 `info` 显示 `IME=1`，且 fcitx5／ibus 正在运行；XWayland 模式要另外设置 XIM |
| 右下角公告弹窗有黑色外框 | XWayland 模式下 Wine 不支持逐像素透明 | 只影响外观，点击 ✕ 关闭即可 |
| 安装路径选不了其他硬盘 | Wine 的文件对话框选不了空文件夹 | 不用选，保持默认路径，见〈[为什么用链接](#为什么用链接把游戏放到另一块硬盘)〉 |
| `petitplanet: warning: …games is a real directory` | 之前已经用默认路径装在 C 盘了 | 把 `…/HoYoPlay/games` 里的内容搬到 `PETIT_GAME_DIR`，删掉空的 `games` 文件夹，再启动一次就会自动创建链接 |
| 第一次启动很久没反应 | umu 正在下载 Steam Linux Runtime | 等它下载完，看 `logs/` 或终端输出 |
| 进程卡住、无法重新启动 | Wine 进程没有结束 | `petitplanet.sh kill` |

### 反馈画面卡住问题

```bash
tools/freeze-recorder.sh          # 开着，重现问题后按 Ctrl+C
```

它会记录 Hyprland 事件，并每秒记下游戏窗口状态、游戏的 CPU 使用率和 GPU 使用率（NVIDIA，用 `nvidia-smi`），写到 `~/Games/PetitPlanet/logs/freeze-*.log`。需要 `socat` 与 `jq`。要看 Wine 这一侧的焦点事件，用 `petitplanet.sh trace` 启动。

## 已知限制

### 输入法候选框

中文可以正常输入，但全屏幕时看不到候选框，窗口模式下候选框则固定出现在游戏窗口左上角。这两个问题本项目都修不了：

- 全屏幕看不到：原生 Wayland 下，候选框是 fcitx5 的弹出窗口，由合成器叠在游戏上。Hyprland 在窗口全屏幕时不会画输入法弹窗（[Hyprland #5399](https://github.com/hyprwm/Hyprland/issues/5399)）。改成「最大化但让游戏以为是全屏幕」候选框就会出现，但游戏画面会被裁掉一部分，不值得。
- 固定在左上角：用 `PROTON_LOG=+imm` 记录打字的过程，游戏完全没有调用 `ImmSetCompositionWindow` / `ImmSetCandidateWindow` 告诉系统输入框在哪里，Wine 也就没有位置可以传给输入法，候选框只好放在窗口原点。

目前的用法：全屏幕下照常打字，用空白键或数字键选字；需要看候选字时，可以暂时切成窗口模式。

## 测试状态

测试环境：Arch Linux（Omarchy）、Hyprland 0.57（Wayland）、RTX 3070（NVIDIA 620.73）、2560×1440 缩放 1.25、GE-Proton11-16、umu-launcher 1.4.4、HoYoPlay 1.20.1.392、fcitx5。

| 项目 | 状态 |
|---|---|
| HoYoPlay 安装 | ✅（Linux 端解开） |
| HoYoPlay 界面、公告、网络 | ✅ |
| 游戏下载到其他硬盘 | ✅ |
| 游戏启动、登录、游玩 | ✅ |
| 过场动画后不卡住 | ✅（原生 Wayland） |
| 游戏内中文输入（fcitx5） | ✅ |
| 输入法候选框 | ⚠️ 全屏幕时不显示；窗口模式下固定在左上角（见〈[已知限制](#已知限制)〉） |
| HoYoPlay 无黑边 | ✅（Hyprland 尺寸规则） |

## 卸载

```bash
~/Games/PetitPlanet/petitplanet.sh kill
rm -rf ~/Games/PetitPlanet                 # 环境
rm -rf /mnt/data/Games/PetitPlanet         # 游戏本体（确认路径！）
rm -f ~/.local/share/applications/petitplanet.desktop \
      ~/.local/share/icons/hicolor/256x256/apps/petitplanet.png
# Hyprland：删掉 ~/.config/hypr/petitplanet.lua 和 hyprland.lua 里的 require 那一行
```

`~/.local/share/umu` 是所有 umu 游戏共用的，没有其他 umu 游戏时才删。

## 免责声明

本项目与 miHoYo / HoYoverse / COGNOSPHERE 无关，只提供在 Linux 上运行官方 Windows 客户端的设置脚本，不包含、也不修改任何游戏文件。在非官方支持的平台上游玩，帐号风险请自行评估。

## 授权

本 repo 的脚本和文档以 [MIT](LICENSE) 授权发布，没有引用别人的代码。

以下都不包含在 repo 里，由 `setup.sh` 从官方来源下载，或由你自己提供，各自依原本的授权使用：

- [umu-launcher](https://github.com/Open-Wine-Components/umu-launcher)（GPL-3.0）
- [GE-Proton](https://github.com/GloriousEggroll/proton-ge-custom)（各组件依其授权）
- Steam Linux Runtime（由 umu 下载）
- HoYoPlay 和《星布谷地》游戏本体（米哈游的专有软件）

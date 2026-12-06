**简体中文** · [繁體中文](README.zh-TW.md) · [English](README.en.md) · [日本語](README.ja.md)

# 在 Linux 上用 Proton 玩《星布谷地》（Petit Planet）

> [!NOTE]
> 这是给 **Linux** 用的，不需要开 Steam，也不会动到你原本的 Steam 设置。如果你用的是 Windows，直接去官网下安装包来装就好
> 本项目跟米哈游没有任何关系，里面也没有附带任何游戏文件
> 我只在 **Arch Linux（Omarchy）+ Hyprland（Wayland）+ NVIDIA RTX 3070** 上实测过，其他桌面环境（像 GNOME、KDE）或 AMD／Intel 显卡我都没测过，另外 `hypr/petitplanet.lua` 也只有 Hyprland 用得到

这是一套让你在 Linux 上用 **umu-launcher + GE-Proton** 独立跑米哈游 HoYoPlay 启动器跟《星布谷地》的脚本

整个环境（Proton、umu 跟 Wine prefix）都会塞在同一个文件夹里面（默认是 `~/Games/PetitPlanet`），不用挂在 Steam 底下，也不会跟其他游戏共用 prefix。umu 跟 GE-Proton 都有锁定版本和校验 checksum，不怕哪天系统或 Steam 更新一下就把能玩的环境搞坏

如果你像我一样系统盘空间不够，也可以直接把游戏本体装去另一块硬盘，启动器和游戏之后照常让 HoYoPlay 自己更新就好。另外脚本默认会走原生 Wayland（winewayland），用来避开我在 NVIDIA + XWayland 下踩到的「过场动画一结束画面就卡死」的坑，游戏里用 fcitx5 打中文也测过可以正常输入（详细可以看下面的[我这边的实测结果](#我这边的实测结果)跟[修不了的已知问题](#修不了的已知问题)）

## 装完会长啥样

跑完 `setup.sh` 之后，电脑里的文件结构大概长这样：

```
~/Games/PetitPlanet/              ← PETIT_HOME（setup.sh 创建）
├── petitplanet.sh                ← 启动器（从本 repo 拷贝过去）
├── petitplanet.env               ← 路径设置（游戏放哪、用哪版 Proton）
├── installer/HoYoPlay_install.exe
├── runtime/
│   ├── umu/umu-run               ← umu-launcher zipapp（锁定版本）
│   └── GE-Proton11-16-x86_64/    ← GE-Proton（锁定版本）
├── prefix/                       ← 这个游戏专属的 Wine prefix
│   └── drive_c/Program Files/HoYoPlay/
│       └── games → /mnt/data/Games/PetitPlanet   ← 链接到另一块硬盘
└── logs/                         ← Proton 日志文件

/mnt/data/Games/PetitPlanet/      ← PETIT_GAME_DIR（游戏本体，好几十 GB）
```

唯一会跑到文件夹外面的是 umu 自己下载的 Steam Linux Runtime 容器（`~/.local/share/umu/steamrt4`，大概 300 MB），那个是所有 umu 游戏共用的

至于这个 repo 里面的文件很简单：`setup.sh` 负责一次把环境建好，`petitplanet.sh` 是平常开游戏用的启动器（会被拷贝到环境文件夹），`hypr/petitplanet.lua` 是 Hyprland 窗口规则，`applications/petitplanet.desktop` 是应用程序菜单的模板，最后 `tools/freeze-recorder.sh` 是我当初抓画面卡死问题时写的调试记录器

## 先确认一下环境

首先你需要一台装了 Vulkan 驱动的 x86_64 Linux 电脑，硬盘空间大概要留个 1.5 GB 给环境本身，游戏本体另外算（建议至少留 50 GB 以上）

然后软件包需要 `curl`、`tar`、`7z`（`7zip` 或 `p7zip`）跟 `python3`，如果你想顺便生成应用程序菜单图标就再装个 `imagemagick`。Arch / Omarchy 直接一行装完：

```bash
sudo pacman -S --needed curl tar 7zip python imagemagick
```

接着还要先去《星布谷地》官网把 Windows 版安装包（文件名大概像 `PetitPlanet_install_ua_xxxxxxxx.exe`）下下来放着

对了，如果要在游戏里打中文，需要支持 `text-input-v3` 的 Wayland 合成器加输入法，我自己是用 **fcitx5** 测的

## 怎么装

### 第一步，拉 repo 跟官方安装包

先把这个 repo clone 下来，然后去官网下载 Windows 版安装包放进 `~/Downloads`（放哪都行，记住路径就好）：

```bash
git clone https://github.com/TW527E/petitplanet-linux-proton.git ~/Projects/petitplanet-linux-proton
cd ~/Projects/petitplanet-linux-proton
```

### 第二步，跑 setup.sh

把刚刚下载的安装包路径传给 `setup.sh`，如果你想把游戏本体放去别块硬盘，就顺便加上 `--game-dir`：

```bash
./setup.sh --installer ~/Downloads/PetitPlanet_install_ua_xxxxxxxx.exe \
           --game-dir /mnt/data/Games/PetitPlanet
```

如果你没有要放别块硬盘，`--game-dir` 可以省略，它默认会放在 `<home>/games`。其他常用的参数还有 `--home`（改环境文件夹位置，默认 `~/Games/PetitPlanet`）、`--proton`（指定别版 GE-Proton，默认 `GE-Proton11-16`）、`--no-desktop`（不要创建应用程序菜单项）跟 `--no-install`（只准备 runtime，先不装 HoYoPlay）

跑下去之后脚本会帮你依次下载 umu-launcher 跟 GE-Proton 并校验 checksum，接着把 `petitplanet.sh` 拷贝过去、写好 `petitplanet.env`，再创建 prefix 并直接从 Linux 端把安装包解开到 `C:\Program Files\HoYoPlay`，把 `games` 文件夹链接到你指定的 `--game-dir`，最后创建「星布谷地」的菜单项跟图标

顺带一提，第一次跑的时候 umu 会去下载 Steam Linux Runtime（大概 300 MB），卡几分钟是正常的，等它跑完就好

### 第三步，加一下 Hyprland 窗口规则

如果你跟我一样用 Hyprland，记得把窗口规则装上去再重载配置：

```bash
cp hypr/petitplanet.lua ~/.config/hypr/petitplanet.lua
echo 'require("hypr.petitplanet")' >> ~/.config/hypr/hyprland.lua
hyprctl reload && hyprctl configerrors
```

这份规则主要处理两件事：第一是让 HoYoPlay 浮动并居中，因为 HoYoPlay 是固定大小的 CEF 窗口，被平铺拉开的话只会画上半部，下半部全黑；第二是把主窗口锁成内容的实际大小，修掉原生 Wayland 下底部多出一条 30 px 黑边的问题

**记得先改文件最上面的 `scale`**，填成 HoYoPlay 打开那块屏幕的缩放比例（可以看 `hyprctl monitors` 里的 `scale`）。HoYoPlay 内容固定是 1280×720 物理像素，规则会帮你除以 `scale` 换算成逻辑大小，没缩放的屏幕就填 `1`

对了，这份规则是用 Hyprland 的 Lua 格式（Omarchy 现在用的格式）。如果你还在用旧的 `hyprland.conf`，大概对应 `windowrule = float, center, class:^(hyp\.exe)$` 跟 `windowrule = size 1024 576, class:^(hyp\.exe)$, title:^(HoYoPlay)$`（不同版本的 Hyprland 语法有点差别，再自己对一下 wiki）

### 第四步，开 HoYoPlay 下载游戏

可以直接在终端跑启动器，或是从应用程序菜单点击「星布谷地」：

```bash
~/Games/PetitPlanet/petitplanet.sh
```

打开之后点击 **获取游戏（Get Game）**，用户协议自己看过再同意

**安装路径千万不要改**，保持默认的 `C:\Program Files\HoYoPlay\games\Petit Planet Game` 就好。那个文件夹已经链接到你的 `--game-dir` 了，剩余空间也会直接显示那块硬盘的容量，接着点击 **开始安装（Start Installation）** 等它下完

千万别手痒跑去 Wine 的文件选择器里面选别的盘，那个对话框其实是要你选「文件」，空文件夹根本选不起来，绕过链接反而会装回 C 盘

### 第五步，开玩

下完之后在 HoYoPlay 里点击 **开始游戏（Start Game）** 就可以进去了

启动的时候日志里会看到反作弊内核驱动 `initDriver Failed` 之类的报错，这是 Wine 本来就加载不了 Windows 内核驱动的正常现象，原神也是这样，不影响进游戏玩

## 平常怎么用

平常要开游戏就点应用程序菜单，或是直接跑 `petitplanet.sh`，它还包了几个实用的子命令：

```bash
P=~/Games/PetitPlanet/petitplanet.sh
$P                 # 启动 HoYoPlay
$P info            # 看现在的路径、版本跟 Wayland 模式
$P kill            # 把这个 prefix 里的进程全杀掉（卡住的时候很好用）
$P run some.exe    # 在同一个 prefix 里跑别的 exe
$P tricks vcrun2022  # 在这个 prefix 里装 winetricks 组件
$P install         # 重装或修复 HoYoPlay（不会动到已经下好的游戏）
$P trace           # 开着 Wine 焦点跟窗口事件日志启动 HoYoPlay
```

那如果想临时切设置，可以直接在命令前面塞环境变量：`PETIT_WAYLAND=0` 可以切回 XWayland；`WAYLANDDRV_IME=0` 可以关掉原生 Wayland 下的输入法集成；`PETIT_GAME_DIR` 跟 `PETIT_PROTON` 默认会读 `petitplanet.env`，有需要也可以直接覆盖

如果要调试的话，加上 `UMU_LOG=debug` 或 `PROTON_LOG=1`，日志文件都会写进 `~/Games/PetitPlanet/logs/`

## 为什么要这样搞

### 为什么用 umu-launcher 跟固定版本的 GE-Proton

[umu-launcher](https://github.com/Open-Wine-Components/umu-launcher) 会把 Proton 放进 Steam Linux Runtime 容器（pressure-vessel）里面跑，环境几乎跟在 Steam 里一样，但你完全不用开 Steam，prefix 跟 Proton 版本也全部自己管。比起直接用系统的 Wine（Arch 滚动更新一下就变了）稳很多，也比加成 Steam 非 Steam 游戏干净，不会跟 Steam 的 compatdata 混在一起

GE-Proton 则是多了很多游戏修正和媒体编解码器，umu 也是预定搭配它的（像 `umu-run winetricks` 就需要 GE-Proton 或 UMU-Proton）。把版本锁死只是为了让已经测通的组合不会莫名其妙被更新搞坏，以后想升级只要重新跑 `setup.sh --proton 新版本`，旧版本还会留在 `runtime/` 里面，真出问题改一下 `petitplanet.env` 的 `PETIT_PROTON` 就能切回来

### 为什么不直接跑官方安装程序

我一开始也是直接跑官方安装程序，结果在 Wine 底下直接弹「Failed to unzip file. Please try again.」给我看

后来查了一下，官方安装程序是先把里面的 `app.7z` 跟 `7z.exe` 解到 `%TEMP%`，再叫 `7z.exe` 解压。但我在同一个 prefix 里手动跑同一支 `7z.exe` 解同一个文件明明就成功，压缩包本身也没坏，显然是安装程序外层自己的逻辑在 Wine 下出包了

既然整个 `.exe` 安装包本身就是一个 7z 容器（用 `7z l PetitPlanet_install_*.exe` 就能直接看到里面），那干脆直接在 Linux 端解开丢进 `C:\Program Files\HoYoPlay`，再把版本文件夹里的 `launcher.exe` 拷贝一份到根目录，最后补上 HoYoPlay 找自己位置用的注册表 `HKLM\...\Uninstall\HYP_1_0_global\InstallPath`

这样装出来的 HoYoPlay 跟官方装的完全一样，之后一样会自己通过 `HYUpdater` 更新

### 为什么用链接把游戏丢去别块硬盘

原本我是想把游戏装去 `/mnt/data`，先在 Wine 里挂了一个 `G:` 盘，结果在 HoYoPlay 里点 **自定义安装路径（Custom installation path）** 时，弹出来的 Wine 文件对话框是要选「文件」的，空文件夹根本选不了

所以后来干脆直接把 HoYoPlay 默认放游戏的文件夹做成符号链接：

```
C:\Program Files\HoYoPlay\games → /mnt/data/Games/PetitPlanet
```

Wine 会直接跟着链接走，所以 HoYoPlay 检查硬盘空间时看到的也是目标硬盘的容量。`petitplanet.sh` 还会把这个目录塞进 `PRESSURE_VESSEL_FILESYSTEMS_RW` 确保容器读写得到，而且每次启动都会检查一次链接还在不在，不见了就自动补回来

对了，放游戏的那块硬盘记得用 Linux 原生文件系统（ext4、btrfs、xfs 之类的），NTFS 跟 exFAT 很容易碰到大小写或权限问题让 Proton 爆炸。我自己是装在 ext4 的机械硬盘（HDD）上，可以玩，只是加载和切场景会比 SSD 慢一点

### 为什么默认走原生 Wayland

原本用 Proton 默认的 XWayland 跑的时候，游戏本身很正常，但几乎每次过场动画结束画面就会直接卡死，要切去别的 workspace 再切回来才会恢复

后来我写了 `tools/freeze-recorder.sh` 跟开 `petitplanet.sh trace` 录了一波，发现卡住的那几秒游戏进程根本没崩，也没有任何窗口抢走焦点，只是 **GPU 使用率直接掉到 0%**，画面停在最后一帧。一换 workspace 窗口隐藏再显示，XWayland 重建呈现路径，GPU 就马上跳回来了

简单讲就是 DXVK 通过 XWayland 送画面那一段在我的 NVIDIA 驱动上卡住了。换成原生 Wayland（`PROTON_ENABLE_WAYLAND=1`）让 Wine 直接把画面交给 Hyprland、完全不走 XWayland 之后，过场卡死就再也没发生过

Proton 之所以没默认开 Wayland，是因为 winewayland 还比较新，有些功能要自己开（像输入法），部分启动器的窗口行为也会怪怪的，大部分游戏走 XWayland 没事就没必要冒险。但《星布谷地》在我这边刚好踩到这个坑，所以我就反过来默认开原生 Wayland，万一你在别的环境遇到问题，设个 `PETIT_WAYLAND=0` 就能切回 XWayland

两种模式我实际测起来的差别大概是这样：

| 项目 | 原生 Wayland（默认） | XWayland（`PETIT_WAYLAND=0`） |
|---|---|---|
| 过场动画后画面卡死 | 没再发生过 | 几乎每次都会卡，要切 workspace 才恢复 |
| 游戏内打中文 | fcitx5 直接能打（开 `WAYLANDDRV_IME=1`） | 要另外设 XIM（我没测） |
| 输入法候选框 | 全屏看不到，窗口模式卡在左上角 | 我没测 |
| HoYoPlay 底部黑边 | 有，靠第三步的 Hyprland 规则修掉 | 没有 |
| 右下角公告弹窗黑框 | 没确认 | 有 |

原生 Wayland 带来的两个小副作用我都顺手处理掉了：winewayland 默认没开输入法集成（`zwp_text_input_v3`），启动器会自动设 `WAYLANDDRV_IME=1` 把它打开；HoYoPlay 窗口多出来那条 30 px 的黑边，就靠第三步的窗口规则把尺寸锁成内容大小

## 踩过的坑

| 症状 | 原因 | 解法 |
|---|---|---|
| 安装程序弹「Failed to unzip file」 | 官方安装程序在 Wine 下解压会失败 | 改用 `petitplanet.sh install`（`setup.sh` 默认就是用这招） |
| HoYoPlay 只画上半部、下半部全黑 | 窗口被平铺拉开了 | 加上[第三步](#第三步加一下-hyprland-窗口规则)的浮动规则，然后重开 HoYoPlay（规则只对新窗口有效） |
| HoYoPlay 底部有一条黑边 | 原生 Wayland 下窗口比实际内容高了 30 px | 加上[第三步](#第三步加一下-hyprland-窗口规则)的规则，确认 `scale` 跟屏幕缩放一致 |
| 过场动画结束后画面卡死，切 workspace 才好 | 游戏跑在 XWayland 上 | 跑 `petitplanet.sh info` 确认是不是显示 `native`，如果是 XWayland 就检查有没有设到 `PETIT_WAYLAND=0` 或是不是在 Wayland 之外启动的 |
| 看不到输入法候选框，或候选框固定在左上角 | Hyprland 全屏不画输入法弹窗；游戏本身也没报告输入框位置 | 这个修不了，详见下面[修不了的已知问题](#修不了的已知问题) |
| 游戏里打不出中文 | 输入法集成没开，或 fcitx5 没在跑 | 确认 `petitplanet.sh info` 显示 `IME=1`，而且 fcitx5 有开着；XWayland 模式要另外设 XIM |
| 右下角公告弹窗有黑色外框 | XWayland 模式下 Wine 不支持逐像素透明 | 不影响使用，点右上角 ✕ 关掉就好 |
| 安装路径选不了别块硬盘 | Wine 的文件对话框选不了空文件夹 | 不要选，保持默认路径，看上面[为什么用链接把游戏丢去别块硬盘](#为什么用链接把游戏丢去别块硬盘) |
| 启动时出现 `warning: …games is a real directory` | 之前已经用默认路径把游戏装进 C 盘了 | 把 `…/HoYoPlay/games` 里的东西搬去 `PETIT_GAME_DIR`，删掉空的 `games` 文件夹，重开一次就会自动建链接 |
| 第一次启动卡很久没画面 | umu 正在下载 Steam Linux Runtime | 等它下完，可以开 `logs/` 或看终端输出 |
| 游戏或启动器卡死重开不了 | Wine 后台进程没关干净 | 跑 `petitplanet.sh kill` 全部清掉 |

顺带一提，如果你也碰到画面卡死想抓原因，可以跑 repo 里的调试工具：

```bash
tools/freeze-recorder.sh          # 开着去复现问题，录完按 Ctrl+C
```

它需要 `socat` 跟 `jq`，会记录 Hyprland 事件跟每秒的游戏窗口状态、CPU 跟 NVIDIA GPU 使用率（用 `nvidia-smi`），写进 `~/Games/PetitPlanet/logs/freeze-*.log`。要看 Wine 那边的焦点事件就改用 `petitplanet.sh trace` 启动

## 修不了的已知问题

目前有一个比较烦但从外部修不了的问题是 **输入法候选框**：在游戏里可以正常打中文，但全屏时完全看不到候选框，切到窗口模式候选框又会死死黏在游戏窗口最左上角

这其实是两个问题撞在一起。全屏看不到是因为原生 Wayland 下候选框是 fcitx5 的弹出窗口，但 Hyprland 在窗口全屏时不会画输入法弹窗（[Hyprland #5399](https://github.com/hyprwm/Hyprland/issues/5399)），我试过把窗口改成「最大化但骗游戏是全屏」，候选框确实出来了，结果游戏画面被裁掉一块，根本没法玩

至于窗口模式黏在左上角，我开 `PROTON_LOG=+imm` 抓过日志，发现游戏从头到尾都没调用过 `ImmSetCompositionWindow` 或 `ImmSetCandidateWindow` 告诉系统输入框在哪里，Wine 拿不到坐标，候选框就只能丢在原点

所以我现在的用法就是全屏照常盲打、用空格键或数字键选字，真的要挑生僻字看候选框时再暂时切一下窗口模式

## 我这边的实测结果

我是在 **Arch Linux（Omarchy）+ Hyprland 0.57（Wayland）+ RTX 3070（NVIDIA 620.73）+ 2560×1440（缩放 1.25）+ GE-Proton11-16 + umu-launcher 1.4.4 + HoYoPlay 1.20.1.392 + fcitx5** 这套环境上测的

目前实测过正常的项目：Linux 端解开安装 HoYoPlay、HoYoPlay 界面和公告网络、把游戏下到另一块硬盘、启动游戏登录游玩、原生 Wayland 下过场动画不再卡死、游戏内用 fcitx5 打中文、以及用 Hyprland 规则消掉 HoYoPlay 底部黑边

唯一不完美的就是上面讲的输入法候选框（全屏不显示、窗口模式固定左上角）

## 不想玩了怎么删

先把进程关掉，再把环境跟游戏文件夹删一删就好（删游戏文件夹前记得确认一下路径）：

```bash
~/Games/PetitPlanet/petitplanet.sh kill
rm -rf ~/Games/PetitPlanet                 # 环境文件夹
rm -rf /mnt/data/Games/PetitPlanet         # 游戏本体（小心确认路径！）
rm -f ~/.local/share/applications/petitplanet.desktop \
      ~/.local/share/icons/hicolor/256x256/apps/petitplanet.png
# Hyprland 用户记得顺便删掉 ~/.config/hypr/petitplanet.lua 跟 hyprland.lua 里那行 require
```

至于 `~/.local/share/umu` 是所有 umu 游戏共用的，确定没在玩别的 umu 游戏再删

## 免责声明

这个项目跟 miHoYo / HoYoverse / COGNOSPHERE 没有任何关系，单纯只放了在 Linux 上跑官方 Windows 客户端的设置脚本，不包含也没修改任何游戏文件。在官方没支持的平台上玩游戏，帐号风险请自己评估

## 授权

这个 repo 里的脚本和文档都用 [MIT](LICENSE) 授权发布，里面没有引用别人的代码

下面这些都不在 repo 里，是 `setup.sh` 从官方来源下载或是你自己准备的，各自按原本的授权走：

- [umu-launcher](https://github.com/Open-Wine-Components/umu-launcher)（GPL-3.0）
- [GE-Proton](https://github.com/GloriousEggroll/proton-ge-custom)（各组件依各自授权）
- Steam Linux Runtime（由 umu 下载）
- HoYoPlay 与《星布谷地》游戏本体（米哈游专有软件）

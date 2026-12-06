**简体中文** · [繁體中文](README.zh-TW.md) · [English](README.en.md) · [日本語](README.ja.md)

# 在 Linux 上用 Proton 玩《星布谷地》（Petit Planet）

> [!NOTE]
> 给 **Linux** 用的，不走 Steam。Windows 直接用官网安装包就好
> 跟米哈游无关，repo 里没有任何游戏文件
> 我只在 **Arch Linux（Omarchy）+ Hyprland（Wayland）+ NVIDIA RTX 3070** 上测过，GNOME／KDE 跟 AMD／Intel 显卡都没碰过。`hypr/petitplanet.lua` 也只有 Hyprland 能用

用 **umu-launcher + GE-Proton** 在 Steam 外面直接跑 HoYoPlay 跟《星布谷地》

我把 Proton、umu 跟 Wine prefix 全塞在同一个文件夹（默认 `~/Games/PetitPlanet`），不跟 Steam 扯上关系，也不跟其他游戏混用 prefix。umu 跟 GE-Proton 版本都锁死加上 checksum 校验，省得哪天滚动更新把好不容易能玩的环境炸掉

游戏本体可以丢去别块硬盘，之后更新一样交给 HoYoPlay 自己跑。默认开了原生 Wayland（winewayland）来闪掉我在 NVIDIA + XWayland 上遇到的过场卡死，游戏里用 fcitx5 打中文也能打（实测状况跟修不了的候选框问题写在下面）

## 装完会长啥样

跑完 `setup.sh` 之后长这样：

```
~/Games/PetitPlanet/              ← PETIT_HOME（setup.sh 创建）
├── petitplanet.sh                ← 启动器（从 repo 拷贝过去）
├── petitplanet.env               ← 路径设置（游戏目录、Proton 版本）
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

唯一留在文件夹外面的是 umu 自己下的 Steam Linux Runtime 容器（`~/.local/share/umu/steamrt4`，约 300 MB），所有 umu 游戏共用

repo 里就这几个东西：`setup.sh` 建环境，`petitplanet.sh` 平常开游戏，`hypr/petitplanet.lua` 放 Hyprland 窗口规则，`applications/petitplanet.desktop` 是菜单模板，`tools/freeze-recorder.sh` 是当初抓过场卡死写的小工具

## 先看下环境

要 x86_64 Linux、有 Vulkan 驱动。环境本身占大概 1.5 GB，游戏本体另外留个 50 GB 以上比较保险

系统软件包要装 `curl`、`tar`、`7z`（`7zip` 或 `p7zip`）、`python3`，想要菜单图标就多装一个 `imagemagick`。Arch / Omarchy：

```bash
sudo pacman -S --needed curl tar 7zip python imagemagick
```

还要先去《星布谷地》官网把 Windows 版安装包下好（文件名像 `PetitPlanet_install_ua_xxxxxxxx.exe`）

游戏里要打中文的话，需要支持 `text-input-v3` 的 Wayland 合成器加输入法，我自己用 **fcitx5**

## 怎么装

### 第一步，拉 repo 跟官方安装包

把 repo clone 下来，官网下的安装包放 `~/Downloads` 或随便哪里都行：

```bash
git clone https://github.com/TW527E/petitplanet-linux-proton.git ~/Projects/petitplanet-linux-proton
cd ~/Projects/petitplanet-linux-proton
```

### 第二步，跑 setup.sh

把安装包路径交给 `setup.sh`，游戏想放别块硬盘就顺便带 `--game-dir`：

```bash
./setup.sh --installer ~/Downloads/PetitPlanet_install_ua_xxxxxxxx.exe \
           --game-dir /mnt/data/Games/PetitPlanet
```

不放别块硬盘的话省略 `--game-dir`，默认会在 `<home>/games`。想改环境路径用 `--home`（默认 `~/Games/PetitPlanet`），换别版 Proton 用 `--proton`（默认 `GE-Proton11-16`），不要菜单项加 `--no-desktop`，只想先装 runtime 不装 HoYoPlay 加 `--no-install`

脚本会自己把 umu-launcher 跟 GE-Proton 下下来校验完 checksum，拷贝 `petitplanet.sh`、写好 `petitplanet.env`，建 prefix 后直接从 Linux 端把安装包解进 `C:\Program Files\HoYoPlay`，把 `games` 链接指到 `--game-dir`，顺手建好「星布谷地」的菜单跟图标

第一次跑 umu 会下大约 300 MB 的 Steam Linux Runtime，卡个几分钟正常

### 第三步，加一下 Hyprland 窗口规则

用 Hyprland 的话把规则拷贝过去重载：

```bash
cp hypr/petitplanet.lua ~/.config/hypr/petitplanet.lua
echo 'require("hypr.petitplanet")' >> ~/.config/hypr/hyprland.lua
hyprctl reload && hyprctl configerrors
```

HoYoPlay 是固定大小的 CEF 窗口，被平铺拉开会只画上半部、下面全黑，所以一定要浮动居中。开了原生 Wayland 后窗口底部还会多一条 30 px 的黑边，这份规则也一并把主窗口锁成内容大小

**拷贝完先改文件最上面的 `scale`**，对齐 `hyprctl monitors` 里那块屏幕的缩放比。HoYoPlay 内容固定是 1280×720 物理像素，规则会自己除以 `scale` 算出逻辑大小（像我屏幕缩放 1.25，算出来就是 1024×576；没缩放填 `1`）

这份规则是 Hyprland 的 Lua 写法（Omarchy 在用的格式）。用旧版 `hyprland.conf` 的话大概写成 `windowrule = float, center, class:^(hyp\.exe)$` 跟 `windowrule = size 1024 576, class:^(hyp\.exe)$, title:^(HoYoPlay)$`，不同版本语法有差，自己对一下 Hyprland wiki

### 第四步，开 HoYoPlay 下载游戏

从应用程序菜单点「星布谷地」，或在终端跑：

```bash
~/Games/PetitPlanet/petitplanet.sh
```

点 **获取游戏（Get Game）**，协议自己看过勾同意

**安装路径不要动**，留默认的 `C:\Program Files\HoYoPlay\games\Petit Planet Game`。这文件夹已经连去 `--game-dir` 了，剩余空间也会直接读那块硬盘，直接点 **开始安装（Start Installation）** 等它下完

别跑去 Wine 文件选择器里点别的盘。那个窗口要你选「文件」，空文件夹根本点不起来，绕开链接反而会装回 C 盘

### 第五步，开玩

下完在 HoYoPlay 点 **开始游戏（Start Game）**

日志里会冒出反作弊驱动 `initDriver Failed`，Wine 本来就跑不了 Windows 内核驱动，原神也一样，不用管它

## 平常怎么用

平常直接点菜单开就好，终端底下 `petitplanet.sh` 还塞了几个子命令：

```bash
P=~/Games/PetitPlanet/petitplanet.sh
$P                 # 开 HoYoPlay
$P info            # 看路径、版本跟 Wayland 模式
$P kill            # 把这个 prefix 的进程全杀掉（卡住时直接清）
$P run some.exe    # 在同一个 prefix 跑别的 exe
$P tricks vcrun2022  # 在这个 prefix 装 winetricks 组件
$P install         # 重装／修复 HoYoPlay（不动已下好的游戏）
$P trace           # 开 Wine 焦点跟窗口事件日志跑 HoYoPlay
```

临时想改设置直接塞环境变量：`PETIT_WAYLAND=0` 切回 XWayland、`WAYLANDDRV_IME=0` 关掉输入法集成、`PETIT_GAME_DIR` 跟 `PETIT_PROTON` 会盖掉 `petitplanet.env` 里的设置

要调试的话前面加 `UMU_LOG=debug` 或 `PROTON_LOG=1`，日志都丢在 `~/Games/PetitPlanet/logs/`

## 为什么要这样搞

### 为什么用 umu-launcher 跟锁死 GE-Proton 版本

[umu-launcher](https://github.com/Open-Wine-Components/umu-launcher) 让 Proton 跑在 Steam Linux Runtime 容器（pressure-vessel）里，环境几乎跟 Steam 一样，但不用开 Steam，prefix 跟 Proton 版本都自己握在手上。系统 Wine 在 Arch 底下滚动更新一下就变，加成非 Steam 游戏又会混进 Steam 的 compatdata，独立放一个文件夹干脆多了

选 GE-Proton 是因为它多包了游戏修正跟编解码器，`umu-run winetricks` 也吃这套。锁死版本纯粹是不想哪天更新完突然进不去游戏；想升级时重跑 `setup.sh --proton 新版本`，旧的还留在 `runtime/` 里，翻车就改 `petitplanet.env` 的 `PETIT_PROTON` 切回去

### 为什么不直接跑官方安装程序

我一开始照常跑官方安装包，结果 Wine 里直接弹「Failed to unzip file. Please try again.」

追了一下，安装程序把内置的 `app.7z` 跟 `7z.exe` 丢进 `%TEMP%` 再叫 7z 解压，但我在同个 prefix 里手动拿那支 `7z.exe` 解同个文件明明就没事，压缩包也没坏，坏的是安装程序自己包在外面那层

既然安装包 `.exe` 本身就是个 7z 文件（`7z l PetitPlanet_install_*.exe` 直接看得到里面），干脆直接在 Linux 端解开丢进 `C:\Program Files\HoYoPlay`，从版本文件夹拷一份 `launcher.exe` 到根目录，再把 HoYoPlay 认家用的注册表 `HKLM\...\Uninstall\HYP_1_0_global\InstallPath` 补进去。装完跟官方装的一模一样，之后照常走 `HYUpdater` 自动更新

### 为什么用链接把游戏放去别块硬盘

我系统盘塞不下好几十 GB，本来想把游戏丢去 `/mnt/data`（一块 ext4 的 2TB 机械硬盘）。一开始先在 Wine 挂了 `G:` 盘，结果在 HoYoPlay 点 **自定义安装路径（Custom installation path）** 弹出来的 Wine 对话框只能选「文件」，空文件夹死活选不了

干脆反过来，直接把 HoYoPlay 默认放游戏的文件夹做成符号链接：

```
C:\Program Files\HoYoPlay\games → /mnt/data/Games/PetitPlanet
```

Wine 会跟着链接走，HoYoPlay 检查空间就直接看到 1.39 TB 可用空间。`petitplanet.sh` 还会把这条路径加进 `PRESSURE_VESSEL_FILESYSTEMS_RW` 确保容器写得进去，每次启动也会顺便检查链接还在不在

放游戏那块硬盘要用 Linux 原生文件系统（ext4、btrfs、xfs），NTFS／exFAT 在 Proton 下很容易因为大小写跟权限出事。机械硬盘（HDD）确定能玩，只是过图加载比 SSD 慢一点，能接受就无所谓

### 为什么默认走原生 Wayland

原本用 Proton 默认的 XWayland 进游戏完全能玩，但过场动画一结束画面几乎必卡死，要切去别的 workspace 再切回来才动

我写了 `tools/freeze-recorder.sh` 挂在后台录，又开 `petitplanet.sh trace` 看 Wine 内部事件，抓到一次很干净的现场：卡住那 15 秒里游戏没崩、窗口也没失焦，但 **GPU 使用率直接掉成 0%**，画面钉死在最后一帧；一换 workspace 切走再切回来，窗口隐藏又显示，GPU 瞬间跳回 37%

卡死点在 DXVK 通过 XWayland 送画面那一段（我这台是 NVIDIA 驱动）。打开原生 Wayland（`PROTON_ENABLE_WAYLAND=1`）让 Wine 直接把画面交给 Hyprland 后，原本 30 秒内卡好几次，换过来连续玩也没再卡过，过场动画直接顺过

Proton 没默认开 Wayland 是因为 winewayland 还算新，像输入法要自己开、部分启动器窗口尺寸还会算歪，多数游戏走 XWayland 没事就不用动。这边刚好撞上 NVIDIA + XWayland 的坑，就反过来默认开 Wayland，真不合就用 `PETIT_WAYLAND=0` 切回去

两种模式在我这台机器上的差别：

| 项目 | 原生 Wayland（默认） | XWayland（`PETIT_WAYLAND=0`） |
|---|---|---|
| 过场动画后画面卡死 | 没再出现过 | 几乎必卡，要切 workspace 才好 |
| 游戏内打中文 | fcitx5 直接能打（开 `WAYLANDDRV_IME=1`） | 要另外设 XIM（没测） |
| 输入法候选框 | 全屏看不到，窗口模式钉在左上角 | 没测 |
| HoYoPlay 底部黑边 | 有，靠第三步的规则裁掉 | 没有 |
| 右下角公告弹窗黑框 | 没确认 | 有 |

原生 Wayland 带来的两个毛病我都顺手解了：winewayland 的 `zwp_text_input_v3` 默认关着，启动器会自动设 `WAYLANDDRV_IME=1` 打开让 fcitx5 能打字；HoYoPlay 底部多出来那 30 px 没画的标题栏黑边，靠第三步的尺寸规则锁掉

## 踩过的坑

| 症状 | 原因 | 解法 |
|---|---|---|
| 安装程序弹「Failed to unzip file」 | 官方安装程序在 Wine 下解压失败 | 改用 `petitplanet.sh install`（`setup.sh` 默认就用这个） |
| HoYoPlay 只画上半部、下半部全黑 | 窗口被平铺拉开 | 加[第三步](#第三步加一下-hyprland-窗口规则)的浮动规则，重开 HoYoPlay（只对新窗口生效） |
| HoYoPlay 底部多一条黑边 | 原生 Wayland 下窗口比内容高 30 px | 加[第三步](#第三步加一下-hyprland-窗口规则)的规则，确认 `scale` 跟屏幕一致 |
| 过场动画完画面卡死，切 workspace 才好 | 跑在 XWayland 上 | 跑 `petitplanet.sh info` 看是不是 `native`；显示 XWayland 就查有没有设到 `PETIT_WAYLAND=0` 或在 Wayland 外启动 |
| 看不到输入法候选框，或黏在左上角 | Hyprland 全屏不画 IME 弹窗；游戏没报告输入框坐标 | 修不了，看下面[修不了的已知问题](#修不了的已知问题) |
| 游戏里打不出中文 | IME 没开，或 fcitx5 没跑 | 确认 `petitplanet.sh info` 显示 `IME=1` 且 fcitx5 在跑；XWayland 要另外设 XIM |
| 右下角公告弹窗有黑框 | XWayland 下 Wine 不支持逐像素透明 | 不影响玩，点右上 ✕ 关掉 |
| 安装路径选不到别块硬盘 | Wine 文件对话框选不了空文件夹 | 不要选，留默认路径，看[为什么用链接把游戏放去别块硬盘](#为什么用链接把游戏放去别块硬盘) |
| 启动报 `warning: …games is a real directory` | 之前用默认路径装进 C 盘了 | 把 `…/HoYoPlay/games` 里的东西搬去 `PETIT_GAME_DIR`，删掉空的 `games` 再重开就会自动建链接 |
| 第一次启动卡很久没画面 | umu 在下 Steam Linux Runtime | 等它下完，看 `logs/` 或终端输出 |
| 卡死重开不了 | Wine 进程没退干净 | 跑 `petitplanet.sh kill` 全砍掉 |

想自己抓画面卡死的话可以直接跑 repo 里的记录器：

```bash
tools/freeze-recorder.sh          # 放着跑，复现卡住后按 Ctrl+C
```

要装 `socat` 跟 `jq`，会把 Hyprland 事件加上每秒的窗口状态、CPU 跟 NVIDIA GPU 使用率（`nvidia-smi`）写进 `~/Games/PetitPlanet/logs/freeze-*.log`。要追 Wine 焦点事件用 `petitplanet.sh trace` 开

## 修不了的已知问题

唯一烦人但外面修不了的是 **输入法候选框**：中文能正常打进去，但全屏下候选框完全不显示，切窗口模式又会钉死在游戏窗口最左上角

全屏看不到是 Hyprland 的老问题，原生 Wayland 下候选框是 fcitx5 的弹窗，Hyprland 在窗口全屏时不会画它（[Hyprland #5399](https://github.com/hyprwm/Hyprland/issues/5399)）。我试过把窗口改成「Hyprland 当它最大化、游戏以为自己全屏」，候选框确实跑出来了，但游戏画面被切掉一块根本没法好好玩，最后还是切回真全屏

窗口模式钉在左上角则是游戏自己的锅。我开 `PROTON_LOG=+imm` 录了一次打字，里面记了 26 次组字更新，但游戏一次都没调用过 `ImmSetCompositionWindow` 或 `ImmSetCandidateWindow` 告诉系统输入框在哪，Wine 没坐标可传，候选框只能丢在 `(0, 0)`

现在我就是全屏直接盲打、靠空格键跟数字键选字，真遇到生僻字要看候选框再暂时切一下窗口模式

## 我这边的实测结果

实测机器：**Arch Linux（Omarchy）+ Hyprland 0.57（Wayland）+ RTX 3070（NVIDIA 620.73）+ 2560×1440（缩放 1.25）+ GE-Proton11-16 + umu-launcher 1.4.4 + HoYoPlay 1.20.1.392 + fcitx5**

Linux 端解压装 HoYoPlay、界面公告联网、游戏下到别块硬盘、进游戏登录游玩、原生 Wayland 过场不卡死、游戏内 fcitx5 打中文、Hyprland 规则消掉 HoYoPlay 黑边，这几项都实机跑过没问题

剩下的遗憾就是上面讲的输入法候选框

## 不想玩了怎么删

先杀进程再删文件夹，删游戏目录前记得看清楚路径：

```bash
~/Games/PetitPlanet/petitplanet.sh kill
rm -rf ~/Games/PetitPlanet                 # 环境文件夹
rm -rf /mnt/data/Games/PetitPlanet         # 游戏本体（确认路径再按回车！）
rm -f ~/.local/share/applications/petitplanet.desktop \
      ~/.local/share/icons/hicolor/256x256/apps/petitplanet.png
# Hyprland：删掉 ~/.config/hypr/petitplanet.lua 跟 hyprland.lua 里那行 require
```

`~/.local/share/umu` 是所有 umu 游戏共用的，没在玩其他 umu 游戏再删

## 免责声明

这 repo 跟 miHoYo / HoYoverse / COGNOSPHERE 毫无关系，单纯只放了在 Linux 跑官方 Windows 客户端的脚本，没包也没改任何游戏文件。在非官方平台玩游戏，帐号风险请自己扛

## 授权

repo 里的脚本跟文档走 [MIT](LICENSE) 授权，没有引用别人的代码

以下都不在 repo 内，由 `setup.sh` 从官方下下来或你自己准备，各自按原授权使用：

- [umu-launcher](https://github.com/Open-Wine-Components/umu-launcher)（GPL-3.0）
- [GE-Proton](https://github.com/GloriousEggroll/proton-ge-custom)（各组件依其授权）
- Steam Linux Runtime（由 umu 下载）
- HoYoPlay 与《星布谷地》游戏本体（米哈游专有软件）

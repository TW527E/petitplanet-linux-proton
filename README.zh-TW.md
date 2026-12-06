[简体中文](README.md) · **繁體中文** · [English](README.en.md) · [日本語](README.ja.md)

# 在 Linux 上用 Proton 玩《星布谷地》（Petit Planet）

> [!NOTE]
> 這是給 **Linux** 用的，不需要開 Steam，也不會動到你原本的 Steam 設定。如果你是用 Windows，直接去官網載安裝檔來裝就好
> 本專案跟米哈遊沒有任何關係，裡面也沒有附任何遊戲檔案
> 我只在 **Arch Linux（Omarchy）+ Hyprland（Wayland）+ NVIDIA RTX 3070** 上實測過，其他桌面環境（像 GNOME、KDE）或 AMD／Intel 顯卡我都沒測過，另外 `hypr/petitplanet.lua` 也只有 Hyprland 用得到

這是一套讓你在 Linux 上用 **umu-launcher + GE-Proton** 獨立跑米哈遊 HoYoPlay 啟動器跟《星布谷地》的腳本

整個環境（Proton、umu 跟 Wine prefix）都會塞在同一個資料夾裡面（預設是 `~/Games/PetitPlanet`），不用掛在 Steam 底下，也不會跟其他遊戲共用 prefix。umu 跟 GE-Proton 都有鎖定版本跟驗 checksum，不怕哪天系統或 Steam 更新一下就把能玩的環境搞壞

如果你像我一樣系統碟空間不夠，也可以直接把遊戲本體裝去另一顆硬碟，啟動器跟遊戲之後照常讓 HoYoPlay 自己更新就好。另外腳本預設會走原生 Wayland（winewayland），用來避開我在 NVIDIA + XWayland 下踩到的「過場動畫一結束畫面就卡死」的坑，遊戲裡用 fcitx5 打中文也測過可以正常輸入（詳細可以看下面的[我這邊的實測結果](#我這邊的實測結果)跟[修不了的已知問題](#修不了的已知問題)）

## 裝完會長怎樣

跑完 `setup.sh` 之後，電腦裡的檔案結構大概長這樣：

```
~/Games/PetitPlanet/              ← PETIT_HOME（setup.sh 創建）
├── petitplanet.sh                ← 啟動器（從本 repo 複製過去）
├── petitplanet.env               ← 路徑設定（遊戲放哪、用哪版 Proton）
├── installer/HoYoPlay_install.exe
├── runtime/
│   ├── umu/umu-run               ← umu-launcher zipapp（鎖定版本）
│   └── GE-Proton11-16-x86_64/    ← GE-Proton（鎖定版本）
├── prefix/                       ← 這個遊戲專屬的 Wine prefix
│   └── drive_c/Program Files/HoYoPlay/
│       └── games → /mnt/data/Games/PetitPlanet   ← 連結到另一顆硬碟
└── logs/                         ← Proton 記錄檔

/mnt/data/Games/PetitPlanet/      ← PETIT_GAME_DIR（遊戲本體，好幾十 GB）
```

唯一會跑到資料夾外面的是 umu 自己下載的 Steam Linux Runtime 容器（`~/.local/share/umu/steamrt4`，大概 300 MB），那個是所有 umu 遊戲共用的

至於這個 repo 裡面的檔案很單純：`setup.sh` 負責一次把環境建好，`petitplanet.sh` 是平常開遊戲用的啟動器（會被複製到環境資料夾），`hypr/petitplanet.lua` 是 Hyprland 視窗規則，`applications/petitplanet.desktop` 是應用程式選單的範本，最後 `tools/freeze-recorder.sh` 是我當初抓畫面卡死問題時寫的除錯記錄器

## 先確認一下環境

首先你需要一台裝了 Vulkan 驅動的 x86_64 Linux 電腦，硬碟空間大概要留個 1.5 GB 給環境本身，遊戲本體另外算（建議至少留 50 GB 以上）

然後套件需要 `curl`、`tar`、`7z`（`7zip` 或 `p7zip`）跟 `python3`，如果你想順便產生應用程式選單圖示就再裝個 `imagemagick`。Arch / Omarchy 直接一行裝完：

```bash
sudo pacman -S --needed curl tar 7zip python imagemagick
```

接著還要先去《星布谷地》官網把 Windows 版安裝檔（檔名大概像 `PetitPlanet_install_ua_xxxxxxxx.exe`）載下來放著

對了，如果要在遊戲裡打中文，需要支援 `text-input-v3` 的 Wayland 合成器加輸入法，我自己是用 **fcitx5** 測的

## 怎麼裝

### 第一步，抓 repo 跟官方安裝檔

先把這個 repo clone 下來，然後去官網下載 Windows 版安裝檔放進 `~/Downloads`（放哪都行，記得路徑就好）：

```bash
git clone https://github.com/TW527E/petitplanet-linux-proton.git ~/Projects/petitplanet-linux-proton
cd ~/Projects/petitplanet-linux-proton
```

### 第二步，跑 setup.sh

把剛剛下載的安裝檔路徑傳給 `setup.sh`，如果你想把遊戲本體放去別顆硬碟，就順便加上 `--game-dir`：

```bash
./setup.sh --installer ~/Downloads/PetitPlanet_install_ua_xxxxxxxx.exe \
           --game-dir /mnt/data/Games/PetitPlanet
```

如果你沒有要放別顆硬碟，`--game-dir` 可以省略，它預設會放在 `<home>/games`。其他常用的參數還有 `--home`（改環境資料夾位置，預設 `~/Games/PetitPlanet`）、`--proton`（指定別版 GE-Proton，預設 `GE-Proton11-16`）、`--no-desktop`（不要創建應用程式選單項目）跟 `--no-install`（只準備 runtime，先不裝 HoYoPlay）

跑下去之後腳本會幫你依序下載 umu-launcher 跟 GE-Proton 並驗證 checksum，接著把 `petitplanet.sh` 複製過去、寫好 `petitplanet.env`，再創建 prefix 並直接從 Linux 端把安裝檔解開到 `C:\Program Files\HoYoPlay`，把 `games` 資料夾連結到你指定的 `--game-dir`，最後創建「星布谷地」的選單項目跟圖示

順帶一提，第一次跑的時候 umu 會去下載 Steam Linux Runtime（大概 300 MB），卡幾分鐘是正常的，等它跑完就好

### 第三步，加一下 Hyprland 視窗規則

如果你跟我一樣用 Hyprland，記得把視窗規則裝上去再重載設定：

```bash
cp hypr/petitplanet.lua ~/.config/hypr/petitplanet.lua
echo 'require("hypr.petitplanet")' >> ~/.config/hypr/hyprland.lua
hyprctl reload && hyprctl configerrors
```

這份規則主要處理兩件事：第一是讓 HoYoPlay 浮動並置中，因為 HoYoPlay 是固定大小的 CEF 視窗，被平鋪拉開的話只會畫上半部，下半部全黑；第二是把主視窗鎖成內容的實際大小，修掉原生 Wayland 下底部多出一條 30 px 黑邊的問題

**記得先改檔案最上面的 `scale`**，填成 HoYoPlay 打開那顆螢幕的縮放比例（可以看 `hyprctl monitors` 裡的 `scale`）。HoYoPlay 內容固定是 1280×720 實體像素，規則會幫你除以 `scale` 換算成邏輯大小，沒縮放的螢幕就填 `1`

對了，這份規則是用 Hyprland 的 Lua 格式（Omarchy 現在用的格式）。如果你還在用舊的 `hyprland.conf`，大概對應 `windowrule = float, center, class:^(hyp\.exe)$` 跟 `windowrule = size 1024 576, class:^(hyp\.exe)$, title:^(HoYoPlay)$`（不同版本的 Hyprland 語法有點差別，再自己對一下 wiki）

### 第四步，開 HoYoPlay 下載遊戲

可以直接在終端機跑啟動器，或是從應用程式選單點擊「星布谷地」：

```bash
~/Games/PetitPlanet/petitplanet.sh
```

打開之後點擊 **取得遊戲（Get Game）**，使用條款自己看過再同意

**安裝路徑千萬不要改**，保持預設的 `C:\Program Files\HoYoPlay\games\Petit Planet Game` 就好。那個資料夾已經連結到你的 `--game-dir` 了，剩餘空間也會直接顯示那顆硬碟的容量，接著點擊 **開始安裝（Start Installation）** 等它載完

千萬別手癢跑去 Wine 的檔案選擇器裡面選別的槽，那個對話框其實是要你選「檔案」，空資料夾根本選不起來，繞過連結反而會裝回 C 槽

### 第五步，開玩

載完之後在 HoYoPlay 裡點擊 **開始遊戲（Start Game）** 就可以進去了

啟動的時候記錄檔裡會看到反作弊核心驅動 `initDriver Failed` 之類的報錯，這是 Wine 本來就載不動 Windows 核心驅動的正常現象，原神也是這樣，不影響進遊戲玩

## 平常怎麼用

平常要開遊戲就點應用程式選單，或是直接跑 `petitplanet.sh`，它還包了幾個實用的子指令：

```bash
P=~/Games/PetitPlanet/petitplanet.sh
$P                 # 啟動 HoYoPlay
$P info            # 看現在的路徑、版本跟 Wayland 模式
$P kill            # 把這個 prefix 裡的程序全殺掉（卡住的時候很好用）
$P run some.exe    # 在同一個 prefix 裡跑別的 exe
$P tricks vcrun2022  # 在這個 prefix 裡裝 winetricks 元件
$P install         # 重裝或修復 HoYoPlay（不會動到已經載好的遊戲）
$P trace           # 開著 Wine 焦點跟視窗事件記錄啟動 HoYoPlay
```

那如果想臨時切設定，可以直接在指令前面塞環境變數：`PETIT_WAYLAND=0` 可以切回 XWayland；`WAYLANDDRV_IME=0` 可以關掉原生 Wayland 下的輸入法整合；`PETIT_GAME_DIR` 跟 `PETIT_PROTON` 預設會讀 `petitplanet.env`，有需要也可以直接覆蓋

如果要除錯的話，加上 `UMU_LOG=debug` 或 `PROTON_LOG=1`，記錄檔都會寫進 `~/Games/PetitPlanet/logs/`

## 為甚麼要這樣搞

### 為甚麼用 umu-launcher 跟固定版本的 GE-Proton

[umu-launcher](https://github.com/Open-Wine-Components/umu-launcher) 會把 Proton 放進 Steam Linux Runtime 容器（pressure-vessel）裡面跑，環境幾乎跟在 Steam 裡一樣，但你完全不用開 Steam，prefix 跟 Proton 版本也全部自己管。比起直接用系統的 Wine（Arch 滾動更新一下就變了）穩很多，也比加成 Steam 非 Steam 遊戲乾淨，不會跟 Steam 的 compatdata 混在一起

GE-Proton 則是多了很多遊戲修正跟媒體編解碼器，umu 也是預定搭配它的（像 `umu-run winetricks` 就需要 GE-Proton 或 UMU-Proton）。把版本鎖死只是為了讓已經測通的組合不會莫名其妙被更新搞壞，以後想升級只要重新跑 `setup.sh --proton 新版本`，舊版本還會留在 `runtime/` 裡面，真出問題改一下 `petitplanet.env` 的 `PETIT_PROTON` 就能切回來

### 為甚麼不直接跑官方安裝程式

我一開始也是直接跑官方安裝程式，結果在 Wine 底下直接跳「Failed to unzip file. Please try again.」給我看

後來查了一下，官方安裝程式是先把裡面的 `app.7z` 跟 `7z.exe` 解到 `%TEMP%`，再叫 `7z.exe` 解壓。但我在同一個 prefix 裡手動跑同一支 `7z.exe` 解同一個檔案明明就成功，壓縮檔本身也沒壞，顯然是安裝程式外層自己的邏輯在 Wine 下出包了

既然整個 `.exe` 安裝檔本身就是一個 7z 容器（用 `7z l PetitPlanet_install_*.exe` 就能直接看到裡面），那乾脆直接在 Linux 端解開丟進 `C:\Program Files\HoYoPlay`，再把版本資料夾裡的 `launcher.exe` 複製一份到根目錄，最後補上 HoYoPlay 找自己位置用的登錄檔 `HKLM\...\Uninstall\HYP_1_0_global\InstallPath`

這樣裝出來的 HoYoPlay 跟官方裝的完全一樣，之後一樣會自己透過 `HYUpdater` 更新

### 為甚麼用連結把遊戲丟去別顆硬碟

原本我是想把遊戲裝去 `/mnt/data`，先在 Wine 裡掛了一個 `G:` 槽，結果在 HoYoPlay 裡點 **自訂安裝路徑（Custom installation path）** 時，跳出來的 Wine 檔案對話框是要選「檔案」的，空資料夾根本選不了

所以後來乾脆直接把 HoYoPlay 預設放遊戲的資料夾做成符號連結：

```
C:\Program Files\HoYoPlay\games → /mnt/data/Games/PetitPlanet
```

Wine 會直接跟著連結走，所以 HoYoPlay 檢查硬碟空間時看到的也是目標硬碟的容量。`petitplanet.sh` 還會把這個目錄塞進 `PRESSURE_VESSEL_FILESYSTEMS_RW` 確保容器讀寫得到，而且每次啟動都會檢查一次連結還在不在，不見了就自動補回來

對了，放遊戲的那顆硬碟記得用 Linux 原生檔案系統（ext4、btrfs、xfs 之類的），NTFS 跟 exFAT 很容易碰到大小寫或權限問題讓 Proton 爆炸。我自己是裝在 ext4 的機械硬碟（HDD）上，可以玩，只是讀取跟切場景會比 SSD 慢一點

### 為甚麼預設走原生 Wayland

原本用 Proton 預設的 XWayland 跑的時候，遊戲本身很正常，但幾乎每次過場動畫結束畫面就會直接卡死，要切去別的 workspace 再切回來才會恢復

後來我寫了 `tools/freeze-recorder.sh` 跟開 `petitplanet.sh trace` 錄了一波，發現卡住的那幾秒遊戲程序根本沒當，也沒有任何視窗搶走焦點，只是 **GPU 使用率直接掉到 0%**，畫面停在最後一格。一換 workspace 視窗隱藏再顯示，XWayland 重建呈現路徑，GPU 就馬上跳回來了

簡單講就是 DXVK 透過 XWayland 送畫面那一段在我的 NVIDIA 驅動上卡住了。換成原生 Wayland（`PROTON_ENABLE_WAYLAND=1`）讓 Wine 直接把畫面交給 Hyprland、完全不走 XWayland 之後，過場卡死就再也沒發生過

Proton 之所以沒預設開 Wayland，是因為 winewayland 還比較新，有些功能要自己開（像輸入法），部分啟動器的視窗行為也會怪怪的，大部分遊戲走 XWayland 沒事就沒必要冒險。但《星布谷地》在我這邊剛好踩到這個坑，所以我就反過來預設開原生 Wayland，萬一你在別的環境遇到問題，設個 `PETIT_WAYLAND=0` 就能切回 XWayland

兩種模式我實際測起來的差別大概是這樣：

| 項目 | 原生 Wayland（預設） | XWayland（`PETIT_WAYLAND=0`） |
|---|---|---|
| 過場動畫後畫面卡死 | 沒再發生過 | 幾乎每次都會卡，要切 workspace 才恢復 |
| 遊戲內打中文 | fcitx5 直接能打（開 `WAYLANDDRV_IME=1`） | 要另外設 XIM（我沒測） |
| 輸入法候選框 | 全螢幕看不到，視窗模式卡在左上角 | 我沒測 |
| HoYoPlay 底部黑邊 | 有，靠第三步的 Hyprland 規則修掉 | 沒有 |
| 右下角公告彈窗黑框 | 沒確認 | 有 |

原生 Wayland 帶來的兩個小副作用我都順手處理掉了：winewayland 預設沒開輸入法整合（`zwp_text_input_v3`），啟動器會自動設 `WAYLANDDRV_IME=1` 把它打開；HoYoPlay 視窗多出來那條 30 px 的黑邊，就靠第三步的視窗規則把尺寸鎖成內容大小

## 踩過的坑

| 症狀 | 原因 | 解法 |
|---|---|---|
| 安裝程式跳「Failed to unzip file」 | 官方安裝程式在 Wine 下解壓會失敗 | 改用 `petitplanet.sh install`（`setup.sh` 預設就是用這招） |
| HoYoPlay 只畫上半部、下半部全黑 | 視窗被平鋪拉開了 | 加上[第三步](#第三步加一下-hyprland-視窗規則)的浮動規則，然後重開 HoYoPlay（規則只對新視窗有效） |
| HoYoPlay 底部有一條黑邊 | 原生 Wayland 下視窗比實際內容高了 30 px | 加上[第三步](#第三步加一下-hyprland-視窗規則)的規則，確認 `scale` 跟螢幕縮放一致 |
| 過場動畫結束後畫面卡死，切 workspace 才好 | 遊戲跑在 XWayland 上 | 跑 `petitplanet.sh info` 確認是不是顯示 `native`，如果是 XWayland 就檢查有沒有設到 `PETIT_WAYLAND=0` 或是不是在 Wayland 之外啟動的 |
| 看不到輸入法候選框，或候選框固定在左上角 | Hyprland 全螢幕不畫輸入法彈窗；遊戲本身也沒回報輸入框位置 | 這個修不了，詳見下面[修不了的已知問題](#修不了的已知問題) |
| 遊戲裡打不出中文 | 輸入法整合沒開，或 fcitx5 沒在跑 | 確認 `petitplanet.sh info` 顯示 `IME=1`，而且 fcitx5 有開著；XWayland 模式要另外設 XIM |
| 右下角公告彈窗有黑色外框 | XWayland 模式下 Wine 不支援逐像素透明 | 不影響使用，點右上角 ✕ 關掉就好 |
| 安裝路徑選不了別顆硬碟 | Wine 的檔案對話框選不了空資料夾 | 不要選，保持預設路徑，看上面[為甚麼用連結把遊戲丟去別顆硬碟](#為甚麼用連結把遊戲丟去別顆硬碟) |
| 啟動時出現 `warning: …games is a real directory` | 之前已經用預設路徑把遊戲裝進 C 槽了 | 把 `…/HoYoPlay/games` 裡的東西搬去 `PETIT_GAME_DIR`，刪掉空的 `games` 資料夾，重開一次就會自動建連結 |
| 第一次啟動卡很久沒畫面 | umu 正在下載 Steam Linux Runtime | 等它載完，可以開 `logs/` 或看終端機輸出 |
| 遊戲或啟動器卡死重開不了 | Wine 背景程序沒關乾淨 | 跑 `petitplanet.sh kill` 全部清掉 |

順帶一提，如果你也碰到畫面卡死想抓原因，可以跑 repo 裡的除錯工具：

```bash
tools/freeze-recorder.sh          # 開著去重現問題，錄完按 Ctrl+C
```

它需要 `socat` 跟 `jq`，會記錄 Hyprland 事件跟每秒的遊戲視窗狀態、CPU 跟 NVIDIA GPU 使用率（用 `nvidia-smi`），寫進 `~/Games/PetitPlanet/logs/freeze-*.log`。要看 Wine 那邊的焦點事件就改用 `petitplanet.sh trace` 啟動

## 修不了的已知問題

目前有一個比較煩但從外部修不了的問題是 **輸入法候選框**：在遊戲裡可以正常打中文，但全螢幕時完全看不到候選框，切到視窗模式候選框又會死死黏在遊戲視窗最左上角

這其實是兩個問題撞在一起。全螢幕看不到是因為原生 Wayland 下候選框是 fcitx5 的彈出視窗，但 Hyprland 在視窗全螢幕時不會畫輸入法彈窗（[Hyprland #5399](https://github.com/hyprwm/Hyprland/issues/5399)），我試過把視窗改成「最大化但騙遊戲是全螢幕」，候選框確實出來了，結果遊戲畫面被裁掉一塊，根本沒法玩

至於視窗模式黏在左上角，我開 `PROTON_LOG=+imm` 抓過記錄，發現遊戲從頭到尾都沒呼叫過 `ImmSetCompositionWindow` 或 `ImmSetCandidateWindow` 告訴系統輸入框在哪裡，Wine 拿不到座標，候選框就只能丟在原點

所以我現在的用法就是全螢幕照常盲打、用空白鍵或數字鍵選字，真的要挑生僻字看候選框時再暫時切一下視窗模式

## 我這邊的實測結果

我是在 **Arch Linux（Omarchy）+ Hyprland 0.57（Wayland）+ RTX 3070（NVIDIA 620.73）+ 2560×1440（縮放 1.25）+ GE-Proton11-16 + umu-launcher 1.4.4 + HoYoPlay 1.20.1.392 + fcitx5** 這套環境上測的

目前實測過正常的項目：Linux 端解開安裝 HoYoPlay、HoYoPlay 介面跟公告網路、把遊戲載去另一顆硬碟、啟動遊戲登入遊玩、原生 Wayland 下過場動畫不再卡死、遊戲內用 fcitx5 打中文、以及用 Hyprland 規則消掉 HoYoPlay 底部黑邊

唯一不完美的就是上面講的輸入法候選框（全螢幕不顯示、視窗模式固定左上角）

## 不想玩了怎麼刪

先把程序關掉，再把環境跟遊戲資料夾刪一刪就好（刪遊戲資料夾前記得確認一下路徑）：

```bash
~/Games/PetitPlanet/petitplanet.sh kill
rm -rf ~/Games/PetitPlanet                 # 環境資料夾
rm -rf /mnt/data/Games/PetitPlanet         # 遊戲本體（小心確認路徑！）
rm -f ~/.local/share/applications/petitplanet.desktop \
      ~/.local/share/icons/hicolor/256x256/apps/petitplanet.png
# Hyprland 使用者記得順便刪掉 ~/.config/hypr/petitplanet.lua 跟 hyprland.lua 裡那行 require
```

至於 `~/.local/share/umu` 是所有 umu 遊戲共用的，確定沒在玩別的 umu 遊戲再刪

## 免責聲明

這個專案跟 miHoYo / HoYoverse / COGNOSPHERE 沒有任何關係，單純只放了在 Linux 上跑官方 Windows 用戶端的設定腳本，不包含也沒修改任何遊戲檔案。在官方沒支援的平台上玩遊戲，帳號風險請自己評估

## 授權

這個 repo 裡的腳本跟文件都用 [MIT](LICENSE) 授權釋出，裡面沒有引用別人的程式碼

下面這些都不在 repo 裡，是 `setup.sh` 從官方來源下載或是你自己準備的，各自照原本的授權走：

- [umu-launcher](https://github.com/Open-Wine-Components/umu-launcher)（GPL-3.0）
- [GE-Proton](https://github.com/GloriousEggroll/proton-ge-custom)（各元件依各自授權）
- Steam Linux Runtime（由 umu 下載）
- HoYoPlay 與《星布谷地》遊戲本體（米哈遊專有軟體）

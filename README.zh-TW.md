[简体中文](README.md) · **繁體中文** · [English](README.en.md) · [日本語](README.ja.md)

# 在 Linux 上用 Proton 遊玩《星布谷地》（Petit Planet）

> [!NOTE]
> - 本專案僅適用於 **Linux**。Steam 為選用，想用手把可參考[透過 Steam Input 使用手把](#透過-steam-input-使用手把)。Windows 使用者直接安裝官方版本即可。
> - 本專案與米哈遊無關，repo 內不包含任何遊戲檔案。
> - 目前僅在 **Arch Linux（Omarchy）+ Hyprland（Wayland）+ NVIDIA RTX 3070** 上實測過，未測試 GNOME、KDE 或 AMD／Intel 顯卡。`hypr/petitplanet.lua` 也僅適用於 Hyprland。

使用 **umu-launcher + GE-Proton** 執行米哈遊的 HoYoPlay 啟動器與《星布谷地》，可以獨立啟動，也可以從 Steam 收藏庫啟動。

整個執行環境（Proton、umu 與 Wine prefix）都集中在同一個資料夾（預設為 `~/Games/PetitPlanet`），不依賴 Steam 用戶端，也不與其他遊戲共用 prefix。umu 與 GE-Proton 皆鎖定版本並驗證 checksum，避免系統或 Steam 更新意外破壞可正常執行的組合。

遊戲本體可以安裝到另一顆硬碟，啟動器與遊戲的後續更新仍由 HoYoPlay 自行處理。腳本預設啟用原生 Wayland（winewayland），以避開 NVIDIA + XWayland 下過場動畫結束後畫面凍結的問題；遊戲內使用 fcitx5 輸入中文也已實測可用（詳見[實測結果](#實測結果)與[已知問題](#已知問題)）。

## 目錄結構

執行完 `setup.sh` 後，資料夾結構如下：

```
~/Games/PetitPlanet/              ← PETIT_HOME（由 setup.sh 創建）
├── petitplanet.sh                ← 啟動器（從本 repo 複製）
├── petitplanet.env               ← 路徑設定（遊戲目錄、Proton 版本）
├── installer/HoYoPlay_install.exe
├── runtime/
│   ├── umu/umu-run               ← umu-launcher zipapp（固定版本）
│   └── GE-Proton11-16-x86_64/    ← GE-Proton（固定版本）
├── prefix/                       ← 專屬 Wine prefix（drive_c 在此）
│   └── drive_c/Program Files/HoYoPlay/
│       └── games → /mnt/data/Games/PetitPlanet   ← 連結到另一顆硬碟
└── logs/                         ← Proton 記錄檔

/mnt/data/Games/PetitPlanet/      ← PETIT_GAME_DIR（遊戲本體，數十 GB）
```

唯一位於資料夾外部的是 umu 自動下載的 Steam Linux Runtime 容器（`~/.local/share/umu/steamrt4`，約 300 MB），由所有 umu 遊戲共用。

本 repo 包含五個主要檔案：`setup.sh` 負責一次建好整個環境，`petitplanet.sh` 是日常啟動器，`hypr/petitplanet.lua` 為 Hyprland 視窗規則，`applications/petitplanet.desktop` 為應用程式選單範本，`tools/freeze-recorder.sh` 則是排查畫面凍結時使用的記錄工具。

## 系統需求

需要 x86_64 Linux 系統與 Vulkan 驅動。環境本身約佔 1.5 GB，遊戲本體需另外預留至少 50 GB 空間。

套件需要 `curl`、`tar`、`7z`（`7zip` 或 `p7zip`）與 `python3`；若需要產生應用程式選單圖示，可再安裝 `imagemagick`。Arch / Omarchy 可直接執行：

```bash
sudo pacman -S --needed curl tar 7zip python imagemagick
```

安裝前請先到《星布谷地》官網下載 Windows 版安裝檔（檔名類似 `PetitPlanet_install_ua_xxxxxxxx.exe`）。

若需在遊戲內輸入中文，系統需要支援 `text-input-v3` 的 Wayland 合成器與輸入法；我這邊是以 **fcitx5** 實測。

## 安裝步驟

### 第一步，下載 repo 與官方安裝檔

先將本 repo clone 到本機，並將官網下載的 Windows 版安裝檔放在 `~/Downloads`（或任意目錄）：

```bash
git clone https://github.com/TW527E/petitplanet-linux-proton.git ~/Projects/petitplanet-linux-proton
cd ~/Projects/petitplanet-linux-proton
```

### 第二步，執行 setup.sh

指定官方安裝檔路徑並執行 `setup.sh`；若想把遊戲本體放到另一顆硬碟，請一併加上 `--game-dir`：

```bash
./setup.sh --installer ~/Downloads/PetitPlanet_install_ua_xxxxxxxx.exe \
           --game-dir /mnt/data/Games/PetitPlanet
```

不需指定另一顆硬碟時可省略 `--game-dir`，預設會放在 `<home>/games`。其他可用參數包含 `--home`（變更環境資料夾，預設 `~/Games/PetitPlanet`）、`--proton`（更換 GE-Proton 版本，預設 `GE-Proton11-16`）、`--no-desktop`（不創建應用程式選單項目）與 `--no-install`（只準備 runtime，先不安裝 HoYoPlay）。

腳本會依序下載 umu-launcher 與 GE-Proton 並驗證 checksum，複製 `petitplanet.sh` 與寫入 `petitplanet.env`，創建 prefix 後直接從 Linux 端將安裝檔解壓到 `C:\Program Files\HoYoPlay`，建立指向 `--game-dir` 的 `games` 連結，最後創建「星布谷地」的選單項目與圖示。

首次執行時 umu 會下載約 300 MB 的 Steam Linux Runtime，需要等待幾分鐘。

### 第三步，加入 Hyprland 視窗規則（Hyprland 使用者）

將視窗規則複製到 Hyprland 設定目錄並重新載入：

```bash
cp hypr/petitplanet.lua ~/.config/hypr/petitplanet.lua
echo 'require("hypr.petitplanet")' >> ~/.config/hypr/hyprland.lua
hyprctl reload && hyprctl configerrors
```

HoYoPlay 是固定大小的 CEF 視窗，被平鋪拉伸時只會繪製上半部、其餘全黑，因此需要設為浮動並置中。此外，在原生 Wayland 下主視窗底部會多出一條 30 px 的黑邊，這份規則也會將主視窗鎖定在內容的實際大小。

**重新載入前請先修改 `petitplanet.lua` 開頭的 `scale`**，填入 HoYoPlay 所在螢幕的縮放比例（見 `hyprctl monitors` 的 `scale`）。HoYoPlay 內容固定為 1280×720 實體像素，規則會除以 `scale` 換算成邏輯尺寸（在我的 1.25 縮放螢幕上是 1024×576；未縮放的螢幕填 `1`）。

這份規則採用 Hyprland 的 Lua 設定格式（Omarchy 目前使用的格式）。若仍使用舊版 `hyprland.conf`，大致對應 `windowrule = float, center, class:^(hyp\.exe|steam_app_[0-9]+)$, title:^(Dialog - )?HoYoPlay$` 與 `windowrule = size 1024 576, class:^(hyp\.exe|steam_app_[0-9]+)$, title:^(HoYoPlay)$`（語法隨 Hyprland 版本略有差異，請對照官方 wiki）。

### 第四步，啟動 HoYoPlay 並下載遊戲

從應用程式選單點擊「星布谷地」，或在終端機執行：

```bash
~/Games/PetitPlanet/petitplanet.sh
```

點擊 **取得遊戲（Get Game）**，自行閱讀並同意使用條款。

**請保持預設安裝路徑**（`C:\Program Files\HoYoPlay\games\Petit Planet Game`）不要修改。這個目錄已經連結到 `--game-dir`，剩餘空間檢查也會直接顯示目標硬碟容量。確認後點擊 **開始安裝（Start Installation）** 等待下載完成。

不要在 Wine 的檔案選擇器裡選擇其他磁碟機。該對話框要求選擇「檔案」，無法選擇空資料夾，繞過連結反而會把遊戲裝回 C 槽。

### 第五步，開始遊戲

下載完成後，在 HoYoPlay 點擊 **開始遊戲（Start Game）** 即可遊玩。

啟動時記錄檔會出現反作弊核心驅動 `initDriver Failed` 類型的訊息。Wine 無法載入 Windows 核心驅動，這屬於正常現象（原神亦同），不影響遊戲執行。

## 透過 Steam Input 使用手把

Steam Input 可以把手把操作對應到鍵盤和滑鼠。從 Steam 啟動時仍沿用原本的 GE-Proton、prefix 和遊戲檔案，更新由 HoYoPlay 處理。

若已安裝舊版，在新版 repo 目錄執行 `install -m 0755 petitplanet.sh ~/Games/PetitPlanet/petitplanet.sh` 即可更新腳本。使用過 `--home` 請換成實際路徑。Hyprland 使用者請同步更新第三步的視窗規則，保留自己的 `scale` 設定。

1. 完全結束 HoYoPlay（含系統匣），接上手把。在 Steam 的「遊戲」選單選擇「新增非 Steam 遊戲至我的收藏庫」。
2. 瀏覽並選取安裝後的 `~/Games/PetitPlanet/petitplanet.sh`，將捷徑命名為 `Petit Planet`。啟動選項留空，保持 Steam 覆蓋介面開啟。請勿選取 Windows 的 `.exe` 或強制使用 Steam Play 相容性工具，腳本已負責啟動 Proton。
3. 在捷徑的「內容 → 控制器」啟用 Steam Input，再從控制器配置中套用社群的鍵鼠配置。找不到時，試著將捷徑改名為 `星布谷地`，或選用「鍵盤（WASD）與滑鼠」範本。
4. 從 Steam 按「開始遊戲」，再於 HoYoPlay 點擊「開始遊戲」。結束遊戲後若 Steam 仍顯示執行中，請一併退出系統匣中的 HoYoPlay。

若手把仍套用桌面配置，可在 Steam 的啟動選項填入 `PETIT_WAYLAND=0 %command%`，重開遊戲改用 XWayland。部分 NVIDIA 環境可能再次遇到過場動畫凍結，清空啟動選項即可恢復預設值。

## 日常使用

平常直接從應用程式選單啟動即可。在終端機中，`petitplanet.sh` 亦提供幾個子指令：

```bash
P=~/Games/PetitPlanet/petitplanet.sh
$P                 # 啟動 HoYoPlay
$P info            # 顯示路徑、版本與 Wayland 模式
$P kill            # 強制結束這個 prefix 內的所有程序（卡住時使用）
$P run some.exe    # 在同一個 prefix 內執行其他 exe
$P tricks vcrun2022  # 在這個 prefix 安裝 winetricks 元件
$P install         # 重新安裝／修復 HoYoPlay（不影響已下載的遊戲）
$P trace           # 開啟 Wine 焦點與視窗事件記錄並啟動 HoYoPlay
```

若要臨時覆蓋設定，可在指令前加上環境變數：`PETIT_WAYLAND=0` 可切回 XWayland，`WAYLANDDRV_IME=0` 可關閉原生 Wayland 的輸入法整合，`PETIT_GAME_DIR` 與 `PETIT_PROTON` 則可覆蓋 `petitplanet.env` 中的路徑設定。

除錯時可加上 `UMU_LOG=debug` 或 `PROTON_LOG=1`，記錄檔會寫入 `~/Games/PetitPlanet/logs/`。

## 設計說明

### 為什麼使用 umu-launcher 與固定版本的 GE-Proton

[umu-launcher](https://github.com/Open-Wine-Components/umu-launcher) 會在 Steam Linux Runtime 容器（pressure-vessel）中執行 Proton，提供與 Steam 幾乎相同的執行環境，平常不需要開啟 Steam。即使把腳本加到 Steam 收藏庫，prefix 與 Proton 版本仍由本專案管理，與 Steam 的 compatdata 分開存放。

GE-Proton 包含額外的遊戲修正與媒體編解碼器，`umu-run winetricks` 也預期搭配它使用。固定版本是為了讓已驗證可用的組合保持不變；需要升級時重新執行 `setup.sh --proton <新版本>` 即可，舊版本會保留在 `runtime/` 內，若有異常可隨時修改 `petitplanet.env` 中的 `PETIT_PROTON` 切回。

### 為什麼不直接執行官方安裝程式

最初直接執行官方安裝程式時，在 Wine 下會跳出「Failed to unzip file. Please try again.」。

排查後發現，安裝程式會先把內含的 `app.7z` 與 `7z.exe` 解壓到 `%TEMP%`，再呼叫 `7z.exe` 執行解壓。但在同一個 prefix 中手動執行同一支 `7z.exe` 解壓同一個檔案完全正常，壓縮檔本身也沒有損壞，失敗的是安裝程式外層自己的流程。

既然安裝檔 `.exe` 本身就是 7z 容器（`7z l PetitPlanet_install_*.exe` 可直接列出內容），`petitplanet.sh install` 便改為直接從 Linux 端解壓到 `C:\Program Files\HoYoPlay`，從版本資料夾複製一份 `launcher.exe` 到根目錄，並寫入 HoYoPlay 識別自身位置所需的登錄檔 `HKLM\...\Uninstall\HYP_1_0_global\InstallPath`。安裝結果與官方安裝程式一致，後續仍由 `HYUpdater` 自動更新。

### 為什麼用符號連結將遊戲放到另一顆硬碟

我的系統碟空間不足，原本打算把遊戲裝到 `/mnt/data`（一顆 ext4 格式的 2 TB 機械硬碟）。最初先在 Wine 裡掛載了 `G:` 槽，但點擊 HoYoPlay 的 **自訂安裝路徑（Custom installation path）** 時，Wine 跳出的檔案對話框只能選擇「檔案」，無法選擇空資料夾。

因此改為直接把 HoYoPlay 預設的遊戲目錄做成符號連結：

```
C:\Program Files\HoYoPlay\games → /mnt/data/Games/PetitPlanet
```

Wine 會直接沿著連結解析路徑，HoYoPlay 的空間檢查隨即正確讀到 1.39 TB 可用空間。`petitplanet.sh` 同時會把該目錄加入 `PRESSURE_VESSEL_FILESYSTEMS_RW` 確保容器可讀寫，每次啟動也會檢查連結是否存在，遺失時自動補回。

遊戲硬碟請使用 Linux 原生檔案系統（ext4、btrfs、xfs），NTFS 與 exFAT 在 Proton 下常因大小寫與權限問題出錯。機械硬碟（HDD）可以正常遊玩，只是載入與切換場景會比 SSD 慢一些。

### 為什麼預設啟用原生 Wayland

在 Proton 預設的 XWayland 模式下，遊戲本身能正常遊玩，但過場動畫結束後畫面幾乎每次都會凍結，必須切換到其他 workspace 再切回來才會恢復。

我用 `tools/freeze-recorder.sh` 在背景記錄，並搭配 `petitplanet.sh trace` 追蹤 Wine 內部事件，抓到一次很明確的記錄：在卡住的 15 秒內，遊戲沒有當機、視窗也沒有失去焦點，但 **GPU 使用率直接掉到 0%**，畫面停在最後一格；切換 workspace 再切回的瞬間（視窗隱藏後重新顯示），GPU 使用率立刻跳回 37%。

問題出在 DXVK 的 swapchain 透過 XWayland 輸出畫面的這一段（測試機為 NVIDIA 驅動）。改用原生 Wayland（`PROTON_ENABLE_WAYLAND=1`）讓 Wine 直接將畫面交給 Hyprland 後，原本 30 秒內會卡住多次的情況完全消失，過場動畫也能順利通過。

Proton 預設仍維持 XWayland，是因為 winewayland 較新，部分功能需手動開啟（例如輸入法），少數啟動器的視窗行為也還不完全一致；多數遊戲走 XWayland 沒有這個問題。但《星布谷地》在這個環境下剛好會觸發 NVIDIA + XWayland 的凍結，因此這裡改為預設啟用 Wayland，若有需要可設定 `PETIT_WAYLAND=0` 切回。

兩種模式在實測環境上的對照：

| 項目 | 原生 Wayland（預設） | XWayland（`PETIT_WAYLAND=0`） |
|---|---|---|
| 過場動畫後畫面凍結 | 未再發生 | 幾乎每次發生，需切換 workspace 恢復 |
| 遊戲內中文輸入 | fcitx5 可直接使用（`WAYLANDDRV_IME=1`） | 需另外設定 XIM（未測試） |
| 輸入法候選框 | 全螢幕不顯示，視窗模式固定在左上角 | 未測試 |
| HoYoPlay 底部黑邊 | 有，由第三步規則修正 | 無 |
| 右下角公告彈窗黑框 | 未確認 | 有 |

原生 Wayland 帶來的兩個副作用皆已處理：winewayland 的 `zwp_text_input_v3` 預設關閉，啟動器會自動設定 `WAYLANDDRV_IME=1` 啟用；HoYoPlay 底部多出的 30 px 未繪製標題列黑邊，則由第三步的視窗尺寸規則修正。

## 踩過的坑

| 症狀 | 原因 | 解法 |
|---|---|---|
| 安裝程式顯示「Failed to unzip file」 | 官方安裝程式在 Wine 下解壓失敗 | 改用 `petitplanet.sh install`（`setup.sh` 預設已採用此方式） |
| HoYoPlay 只繪製上半部、下半部全黑 | 視窗被平鋪拉伸 | 加入[第三步](#第三步加入-hyprland-視窗規則hyprland-使用者)的浮動規則，並重開 HoYoPlay（規則僅對新視窗生效） |
| HoYoPlay 底部多出一條黑邊 | 原生 Wayland 下視窗比內容高 30 px | 加入[第三步](#第三步加入-hyprland-視窗規則hyprland-使用者)的規則，並確認 `scale` 與螢幕縮放一致 |
| 過場動畫結束後畫面凍結，切 workspace 才恢復 | 遊戲執行在 XWayland 上 | 執行 `petitplanet.sh info` 確認是否顯示 `native`；若為 XWayland，請檢查是否設了 `PETIT_WAYLAND=0` 或是否在 Wayland 工作階段外啟動 |
| 看不到輸入法候選框，或固定出現在左上角 | Hyprland 全螢幕不繪製 IME 彈窗；遊戲未回報輸入框座標 | 無法從外部修正，詳見[已知問題](#已知問題) |
| 遊戲內打不出中文 | IME 整合未開啟，或 fcitx5 未執行 | 確認 `petitplanet.sh info` 顯示 `IME=1` 且 fcitx5 正在執行；XWayland 模式需另設 XIM |
| 右下角公告彈窗出現黑色外框 | XWayland 模式下 Wine 不支援逐像素透明 | 僅影響外觀，點擊右上角 ✕ 關閉即可 |
| 安裝路徑無法選擇其他硬碟 | Wine 檔案對話框無法選擇空資料夾 | 保持預設路徑即可，詳見[為什麼用符號連結將遊戲放到另一顆硬碟](#為什麼用符號連結將遊戲放到另一顆硬碟) |
| 啟動時出現 `warning: …games is a real directory` | 之前已用預設路徑安裝到 C 槽 | 將 `…/HoYoPlay/games` 內的檔案搬移至 `PETIT_GAME_DIR`，刪除空的 `games` 資料夾，重新啟動即會自動重建連結 |
| 首次啟動停滯很久沒有畫面 | umu 正在下載 Steam Linux Runtime | 等待下載完成，可查看 `logs/` 或終端機輸出 |
| 遊戲或啟動器卡住無法重新開啟 | Wine 背景程序未結束 | 執行 `petitplanet.sh kill` 強制結束 |

若遇到畫面凍結想自行記錄除錯，可執行 repo 內的記錄腳本：

```bash
tools/freeze-recorder.sh          # 保持執行，重現問題後按 Ctrl+C 停止
```

此腳本需要 `socat` 與 `jq`，會將 Hyprland 事件以及每秒的視窗狀態、CPU 與 NVIDIA GPU 使用率（`nvidia-smi`）寫入 `~/Games/PetitPlanet/logs/freeze-*.log`。若要觀察 Wine 端的焦點事件，請改用 `petitplanet.sh trace` 啟動。

## 已知問題

目前有一個無法從外部修正的限制是 **輸入法候選框**：遊戲內可以正常輸入中文，但全螢幕時看不到候選框，切換至視窗模式則會固定出現在遊戲視窗左上角。

全螢幕看不到是因為在原生 Wayland 下，候選框由 fcitx5 以彈出視窗繪製，而 Hyprland 在視窗全螢幕時不會繪製輸入法彈窗（[Hyprland #5399](https://github.com/hyprwm/Hyprland/issues/5399)）。我曾測試將視窗改為「Hyprland 視為最大化、遊戲以為是全螢幕」，候選框確實會出現，但遊戲畫面會被裁切掉一部分，最後還是改回真正的全螢幕。

視窗模式固定在左上角則是遊戲本身的問題。開啟 `PROTON_LOG=+imm` 記錄打字過程後，可以看到 26 次組字更新，但遊戲從未呼叫 `ImmSetCompositionWindow` 或 `ImmSetCandidateWindow` 回報輸入框位置，Wine 沒有座標可轉交給輸入法，候選框只能落在 `(0, 0)`。

目前的實際用法是全螢幕下直接盲打、以空白鍵或數字鍵選字，需要確認生僻字時再暫時切換到視窗模式。

## 實測結果

測試環境：**Arch Linux（Omarchy）+ Hyprland 0.57（Wayland）+ RTX 3070（NVIDIA 620.73）+ 2560×1440（縮放 1.25）+ GE-Proton11-16 + umu-launcher 1.4.4 + HoYoPlay 1.20.1.392 + fcitx5**。

已於實機確認正常的項目包含：Linux 端解壓安裝 HoYoPlay、啟動器介面／公告／網路連線、將遊戲下載至另一顆硬碟、遊戲啟動／登入／遊玩、原生 Wayland 下過場動畫不再凍結、遊戲內以 fcitx5 輸入中文，以及透過 Hyprland 規則消除 HoYoPlay 底部黑邊。

目前唯一未解的瑕疵為上述輸入法候選框顯示問題。

## 解除安裝

先結束背景程序，再刪除環境與遊戲資料夾（刪除遊戲目錄前請務必確認路徑）：

```bash
~/Games/PetitPlanet/petitplanet.sh kill
rm -rf ~/Games/PetitPlanet                 # 環境資料夾
rm -rf /mnt/data/Games/PetitPlanet         # 遊戲本體（請先確認路徑！）
rm -f ~/.local/share/applications/petitplanet.desktop \
      ~/.local/share/icons/hicolor/256x256/apps/petitplanet.png
# Hyprland 使用者請一併刪除 ~/.config/hypr/petitplanet.lua 與 hyprland.lua 中的 require 行
```

`~/.local/share/umu` 由所有 umu 遊戲共用，確認沒有其他 umu 遊戲時再刪除。

## 免責聲明

本專案與 miHoYo / HoYoverse / COGNOSPHERE 無關，僅提供在 Linux 上執行官方 Windows 用戶端的設定腳本，不包含亦不修改任何遊戲檔案。在非官方支援的平台上遊玩，帳號風險請自行評估。

## 授權

本 repo 中的腳本與文件採用 [MIT](LICENSE) 授權釋出，未引用第三方程式碼。

以下元件均不包含於本 repo 內，由 `setup.sh` 自官方來源下載或由使用者自行準備，各自依原始授權條款使用：

- [umu-launcher](https://github.com/Open-Wine-Components/umu-launcher)（GPL-3.0）
- [GE-Proton](https://github.com/GloriousEggroll/proton-ge-custom)（各元件依其授權）
- Steam Linux Runtime（由 umu 下載）
- HoYoPlay 與《星布谷地》遊戲本體（米哈遊專有軟體）

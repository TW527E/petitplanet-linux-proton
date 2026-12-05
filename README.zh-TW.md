[简体中文](README.md) · **繁體中文** · [English](README.en.md) · [日本語](README.ja.md)

# 在 Linux 上用 Proton 遊玩《星布谷地》（Petit Planet）

> [!NOTE]
> 這是給 **Linux** 用的，不需要也不經過 Steam。在 Windows 上直接用官方安裝程式就好。
> 本專案不是米哈遊官方的東西，也不包含任何遊戲檔案。
> 測試環境是 Hyprland（Wayland）+ NVIDIA 顯卡。其他桌面環境（GNOME、KDE 等）和 AMD／Intel 顯卡沒有測試過；`hypr/petitplanet.lua` 只有 Hyprland 用得到。

用 umu-launcher + GE-Proton，在 Steam 之外跑米哈遊的 HoYoPlay 啟動器與《星布谷地》。

- Proton、umu 與 Wine prefix 全放在同一個資料夾（預設 `~/Games/PetitPlanet`），不依賴 Steam 用戶端，也不和其他遊戲共用 prefix。
- umu 與 GE-Proton 鎖定版本並驗證 checksum，系統或 Steam 更新不會改到它們。
- 遊戲可以放在另一顆硬碟：HoYoPlay 預設的安裝路徑會連結到你指定的目錄。
- 啟動器和遊戲照常由 HoYoPlay 自己更新。
- 預設走原生 Wayland（winewayland），避開 NVIDIA + XWayland 在過場動畫後畫面卡住的問題，中文輸入法（fcitx5）也能用。

> 目前狀態：HoYoPlay、遊戲下載、遊戲本體、過場動畫、中文輸入都已實機確認。詳見〈[測試狀態](#測試狀態)〉。

## 目錄結構

```
~/Games/PetitPlanet/              ← PETIT_HOME（setup.sh 創建）
├── petitplanet.sh                ← 啟動器（從本 repo 複製）
├── petitplanet.env               ← 路徑設定（遊戲目錄、Proton 版本）
├── installer/HoYoPlay_install.exe
├── runtime/
│   ├── umu/umu-run               ← umu-launcher zipapp（固定版本）
│   └── GE-Proton11-16-x86_64/    ← GE-Proton（固定版本）
├── prefix/                       ← 專屬 Wine prefix（drive_c 在這裡）
│   └── drive_c/Program Files/HoYoPlay/
│       └── games → /mnt/data/Games/PetitPlanet   ← 連結到遊戲硬碟
└── logs/                         ← Proton 記錄檔

/mnt/data/Games/PetitPlanet/      ← PETIT_GAME_DIR（遊戲本體，數十 GB）
```

唯一放在外面的是 umu 自動下載的 Steam Linux Runtime 容器（`~/.local/share/umu/steamrt4`，約 300 MB），所有 umu 遊戲共用。

### Repo 內容

| 檔案 | 用途 |
|---|---|
| `setup.sh` | 一次建好整個環境 |
| `petitplanet.sh` | 啟動器（setup.sh 會複製到環境資料夾） |
| `hypr/petitplanet.lua` | Hyprland 視窗規則 |
| `applications/petitplanet.desktop` | 應用程式選單項目範本 |
| `tools/freeze-recorder.sh` | 除錯用：記錄畫面卡住前後的視窗與 GPU 狀態 |

## 需求

| 項目 | 說明 |
|---|---|
| 系統 | x86_64 Linux，有 Vulkan 驅動（NVIDIA 專有驅動 / Mesa 都可以） |
| 套件 | `curl`、`tar`、`7z`（`7zip` 或 `p7zip`）、`python3`；選用：`imagemagick`（產生選單圖示） |
| 空間 | 環境約 1.5 GB；遊戲本體另計（請預留 50 GB 以上） |
| 安裝檔 | 從官網下載的 `PetitPlanet_install_*.exe` |
| 中文輸入（選用） | 支援 `text-input-v3` 的 Wayland 合成器 + fcitx5 或 ibus |

Arch / Omarchy：

```bash
sudo pacman -S --needed curl tar 7zip python imagemagick
```

## 安裝步驟

### 1. 取得 repo 與官方安裝檔

```bash
git clone https://github.com/TW527E/petitplanet-linux-proton.git ~/Projects/petitplanet-linux-proton
cd ~/Projects/petitplanet-linux-proton
```

到《星布谷地》官網下載 Windows 版安裝檔（檔名類似 `PetitPlanet_install_ua_xxxxxxxx.exe`）。

### 2. 執行 setup.sh

```bash
./setup.sh --installer ~/Downloads/PetitPlanet_install_ua_xxxxxxxx.exe \
           --game-dir /mnt/data/Games/PetitPlanet
```

| 參數 | 預設值 | 用途 |
|---|---|---|
| `--installer` | （第一次必填） | 官方安裝檔路徑 |
| `--home` | `~/Games/PetitPlanet` | 環境放在哪裡 |
| `--game-dir` | `<home>/games` | 遊戲本體放在哪裡（可以是另一顆硬碟） |
| `--proton` | `GE-Proton11-16` | 換其他 GE-Proton 版本 |
| `--no-desktop` | | 不創建應用程式選單項目 |
| `--no-install` | | 只準備 runtime，不安裝 HoYoPlay |

它會依序：

1. 下載 umu-launcher zipapp 並驗證 sha256。
2. 下載 GE-Proton 並用官方 `.sha512sum` 驗證。
3. 把 `petitplanet.sh` 複製到環境資料夾，寫入 `petitplanet.env`。
4. 創建 prefix，從 Linux 端把安裝檔解開到 `C:\Program Files\HoYoPlay`（原因見〈[為什麼不直接跑官方安裝程式](#為什麼不直接跑官方安裝程式)〉）。
5. 把 HoYoPlay 的 `games` 資料夾連結到 `--game-dir`。
6. 創建應用程式選單項目「星布谷地」與圖示。

第一次執行時，umu 會下載 Steam Linux Runtime，需要幾分鐘。

### 3.（Hyprland 使用者）加入視窗規則

```bash
cp hypr/petitplanet.lua ~/.config/hypr/petitplanet.lua
echo 'require("hypr.petitplanet")' >> ~/.config/hypr/hyprland.lua
hyprctl reload && hyprctl configerrors
```

規則做兩件事：

- 讓 HoYoPlay 浮動並置中。HoYoPlay 是固定大小的 CEF 視窗，被平鋪時只會畫上半部，其餘全黑。
- 把主視窗固定成內容的大小。在原生 Wayland 下，HoYoPlay 的視窗會比內容高 30 px（它從不繪製的標題列），底部多出一條黑邊。

**請先改檔案開頭的 `scale`**，設成 HoYoPlay 所在螢幕的縮放比例（`hyprctl monitors` 裡的 `scale`）。HoYoPlay 的內容固定是 1280×720 實體像素，規則會換算成 `1280/scale × 720/scale` 的邏輯尺寸。縮放 1.0 的螢幕就填 `1`。

> 規則用的是 Hyprland 的 Lua 設定格式（Omarchy 目前的格式）。如果你用舊的 `hyprland.conf`，等效寫法大致是
> `windowrule = float, center, class:^(hyp\.exe)$` 和 `windowrule = size 1024 576, class:^(hyp\.exe)$, title:^(HoYoPlay)$`（語法依版本可能不同，請對照 Hyprland wiki）。

### 4. 啟動 HoYoPlay、下載遊戲

```bash
~/Games/PetitPlanet/petitplanet.sh
```

或從應用程式選單點「星布谷地」。

1. 點擊 **Get Game**，自行閱讀並同意使用條款。
2. **安裝路徑保持預設**（`C:\Program Files\HoYoPlay\games\Petit Planet Game`），不要改。這個路徑已經連結到 `--game-dir`，空間檢查也會顯示那顆硬碟的容量。
3. 點擊 **Start Installation**，等下載完成。

> 不要在 Wine 的檔案選擇器裡選別的槽。那個對話框要的是「檔案」，選不了空資料夾，而且繞過連結反而會讓遊戲裝回 C 槽。

### 5. 開始遊戲

下載完成後，在 HoYoPlay 點擊 **Start Game**。

啟動時記錄檔裡會出現反作弊核心驅動 `initDriver Failed` 之類的訊息，這是 Wine 載入不了 Windows 核心驅動的正常現象，遊戲照樣能玩。

## 日常使用

```bash
P=~/Games/PetitPlanet/petitplanet.sh
$P                 # 啟動 HoYoPlay
$P info            # 顯示路徑、版本與 Wayland 模式
$P kill            # 強制結束這個 prefix 的所有程序（卡住時用）
$P run some.exe    # 在同一個 prefix 執行其他 exe
$P tricks vcrun2022  # 在這個 prefix 裝 winetricks 元件
$P install         # 重新安裝／修復 HoYoPlay（不影響已下載的遊戲）
$P trace           # 啟動 HoYoPlay，並記錄 Wine 的焦點與視窗事件
```

### 環境變數

| 變數 | 預設 | 用途 |
|---|---|---|
| `PETIT_WAYLAND` | `1` | `0` 改回 XWayland |
| `WAYLANDDRV_IME` | `1`（原生 Wayland 時） | `0` 關掉輸入法整合 |
| `PETIT_GAME_DIR` | 來自 `petitplanet.env` | 遊戲目錄 |
| `PETIT_PROTON` | 來自 `petitplanet.env` | 使用哪一份 Proton |

除錯時加上 `UMU_LOG=debug` 或 `PROTON_LOG=1`，記錄檔會寫進 `~/Games/PetitPlanet/logs/`。

## 原理與設計決策

### 為什麼用 umu-launcher？

[umu-launcher](https://github.com/Open-Wine-Components/umu-launcher) 會讓 Proton 跑在 Steam Linux Runtime 容器（pressure-vessel）裡，環境和在 Steam 上跑幾乎一樣，但不需要開 Steam，prefix 和 Proton 版本也都由我們自己指定。這比直接用系統 Wine 穩定（系統 Wine 隨滾動更新變動），也比把遊戲加成 Steam 非 Steam 遊戲乾淨（不會混進 Steam 的 compatdata）。

### 為什麼用 GE-Proton，且固定版本？

GE-Proton 包含額外的遊戲修正與媒體編解碼器，umu 也預期搭配它（`umu-run winetricks` 需要 GE-Proton 或 UMU-Proton）。固定版本是為了讓能用的組合維持不變。要升級時用 `--proton` 指定新版本，舊版本仍留在 `runtime/` 可以切回去（改 `petitplanet.env` 的 `PETIT_PROTON`）。

### 為什麼不直接跑官方安裝程式？

官方安裝程式在 Wine 下會跳出「Failed to unzip file. Please try again.」。追查結果：

- 安裝程式把內含的 `app.7z` 和 `7z.exe` 解到 `%TEMP%`，再呼叫 7z 解壓。
- 在同一個 prefix 裡手動執行同一支 `7z.exe` 解同一個檔案是成功的，壓縮檔本身也完好。
- 所以失敗的是安裝程式自己包在外面的那層邏輯，不是資料或解壓工具。

既然安裝檔本身就是一個 7z 容器（`7z l PetitPlanet_install_*.exe` 可以直接列出內容），這裡直接在 Linux 端解開，放到它原本會去的位置 `C:\Program Files\HoYoPlay`，再補上：

- 根目錄的 `launcher.exe`（從版本資料夾複製一份，和官方安裝結果一致）。
- 登錄檔 `HKLM\...\Uninstall\HYP_1_0_global\InstallPath`，HoYoPlay 靠它找到自己。

安裝完之後的 HoYoPlay 和官方安裝的完全相同，之後也照常由 `HYUpdater` 自行更新。

### 為什麼用連結把遊戲放到另一顆硬碟？

HoYoPlay 的「選擇安裝路徑」會打開 Wine 的檔案對話框，它要的是檔案，選不了空資料夾。所以這裡讓預設路徑本身就在目標硬碟上：

```
C:\Program Files\HoYoPlay\games  →  /mnt/data/Games/PetitPlanet
```

Wine 會跟著連結走，所以剩餘空間檢查顯示的是目標硬碟的容量。另外 `petitplanet.sh` 把這個目錄加進 `PRESSURE_VESSEL_FILESYSTEMS_RW`，確保容器內一定能讀寫，並且每次啟動都會檢查連結，不見了就補回。

> 遊戲硬碟請用 Linux 原生檔案系統（ext4、btrfs、xfs）。NTFS／exFAT 有大小寫與權限問題，Proton 遊戲常因此出錯。
> 傳統硬碟（HDD）可以用，但讀取和場景切換會比 SSD 慢。

### 為什麼預設用原生 Wayland？

在 XWayland（Proton 的預設）下，遊戲常在過場動畫結束後畫面凍結，切到別的 workspace 再切回來才恢復。用 `tools/freeze-recorder.sh` 記錄凍結前後的狀態：

- 遊戲程序還在跑，但 GPU 使用率掉到 0%，畫面停在最後一格。
- 這段時間視窗沒有任何焦點或狀態變化，不是遊戲失去焦點後自己暫停。
- 切 workspace 會讓視窗被隱藏再顯示，XWayland 重建了呈現路徑，畫面就恢復了。

所以卡住的是 DXVK 的 swapchain 透過 XWayland 送畫面的那一段，測試機用的是 NVIDIA 驅動。改用 winewayland（`PROTON_ENABLE_WAYLAND=1`）後，Wine 直接把畫面交給 Wayland 合成器，不經過 XWayland，這個問題就沒再發生。

Proton 預設不用 Wayland，是因為 winewayland 還比較新，有些功能要另外打開（例如輸入法），部分遊戲和啟動器的視窗行為也還不完全一致。多數遊戲在 XWayland 下沒有這個問題，所以 Proton 保守地維持 XWayland。這個遊戲剛好踩到 NVIDIA + XWayland 的問題，所以這裡反過來預設 Wayland，需要時用 `PETIT_WAYLAND=0` 切回去。

兩種模式實際用起來的差別：

| | 原生 Wayland（預設） | XWayland（`PETIT_WAYLAND=0`） |
|---|---|---|
| 過場動畫後畫面凍結 | 沒再發生 | 常發生，切 workspace 才恢復 |
| 中文輸入 | fcitx5／ibus 可以直接用（`WAYLANDDRV_IME=1`） | 要另外設定 XIM（沒測試） |
| 輸入法候選框 | 全螢幕看不到，視窗模式在左上角 | 沒測試 |
| HoYoPlay 底部黑邊 | 有，用〈步驟 3〉的規則修正 | 沒有 |
| 公告彈窗黑框 | 沒確認 | 有 |

開了原生 Wayland 之後，有兩個副作用要處理：

- 輸入法：winewayland 的輸入法支援（`zwp_text_input_v3`）預設關閉，啟動器會設 `WAYLANDDRV_IME=1` 打開，fcitx5 / ibus 就能在遊戲內輸入中文。
- HoYoPlay 底部黑邊：視窗比內容高 30 px，由〈步驟 3〉的尺寸規則修正。

## 疑難排解

| 症狀 | 原因 | 解法 |
|---|---|---|
| 安裝程式顯示「Failed to unzip file」 | 官方安裝程式在 Wine 下解壓失敗 | 改用 `petitplanet.sh install`（setup.sh 預設就是這樣做） |
| HoYoPlay 只畫上半部、下半部全黑 | 視窗被平鋪了 | 加上〈步驟 3〉的浮動規則，然後重開 HoYoPlay（規則只對新視窗生效） |
| HoYoPlay 底部有一條黑邊 | 原生 Wayland 下視窗比內容高 30 px | 加上〈步驟 3〉的規則，並確認 `scale` 和螢幕縮放一致 |
| 過場動畫結束後畫面卡住，切 workspace 才恢復 | 跑在 XWayland 上 | 確認 `petitplanet.sh info` 顯示 `Wayland native`；顯示 XWayland 的話，檢查是否設了 `PETIT_WAYLAND=0`，或是否在 Wayland 工作階段之外啟動 |
| 看不到輸入法候選框，或候選框在左上角 | Hyprland 全螢幕不畫輸入法彈窗；遊戲沒有回報輸入框位置 | 修不了，見〈[已知限制](#已知限制)〉 |
| 遊戲裡打不出中文 | 輸入法整合沒開，或輸入法沒在執行 | 確認 `info` 顯示 `IME=1`，且 fcitx5／ibus 正在執行；XWayland 模式要另外設定 XIM |
| 右下角公告彈窗有黑色外框 | XWayland 模式下 Wine 不支援逐像素透明 | 只影響外觀，點擊 ✕ 關閉即可 |
| 安裝路徑選不了其他硬碟 | Wine 的檔案對話框選不了空資料夾 | 不用選，保持預設路徑，見〈[為什麼用連結](#為什麼用連結把遊戲放到另一顆硬碟)〉 |
| `petitplanet: warning: …games is a real directory` | 之前已經用預設路徑裝在 C 槽了 | 把 `…/HoYoPlay/games` 裡的內容搬到 `PETIT_GAME_DIR`，刪掉空的 `games` 資料夾，再啟動一次就會自動創建連結 |
| 第一次啟動很久沒反應 | umu 正在下載 Steam Linux Runtime | 等它下載完，看 `logs/` 或終端機輸出 |
| 程序卡住、無法重新啟動 | Wine 程序沒有結束 | `petitplanet.sh kill` |

### 回報畫面卡住問題

```bash
tools/freeze-recorder.sh          # 開著，重現問題後按 Ctrl+C
```

它會記錄 Hyprland 事件，並每秒記下遊戲視窗狀態、遊戲的 CPU 使用率和 GPU 使用率（NVIDIA，用 `nvidia-smi`），寫到 `~/Games/PetitPlanet/logs/freeze-*.log`。需要 `socat` 與 `jq`。要看 Wine 這一側的焦點事件，用 `petitplanet.sh trace` 啟動。

## 已知限制

### 輸入法候選框

中文可以正常輸入，但全螢幕時看不到候選框，視窗模式下候選框則固定出現在遊戲視窗左上角。這兩個問題本專案都修不了：

- 全螢幕看不到：原生 Wayland 下，候選框是 fcitx5 的彈出視窗，由合成器疊在遊戲上。Hyprland 在視窗全螢幕時不會畫輸入法彈窗（[Hyprland #5399](https://github.com/hyprwm/Hyprland/issues/5399)）。改成「最大化但讓遊戲以為是全螢幕」候選框就會出現，但遊戲畫面會被裁掉一部分，不值得。
- 固定在左上角：用 `PROTON_LOG=+imm` 記錄打字的過程，遊戲完全沒有呼叫 `ImmSetCompositionWindow` / `ImmSetCandidateWindow` 告訴系統輸入框在哪裡，Wine 也就沒有位置可以傳給輸入法，候選框只好放在視窗原點。

目前的用法：全螢幕下照常打字，用空白鍵或數字鍵選字；需要看候選字時，可以暫時切成視窗模式。

## 測試狀態

測試環境：Arch Linux（Omarchy）、Hyprland 0.57（Wayland）、RTX 3070（NVIDIA 620.73）、2560×1440 縮放 1.25、GE-Proton11-16、umu-launcher 1.4.4、HoYoPlay 1.20.1.392、fcitx5。

| 項目 | 狀態 |
|---|---|
| HoYoPlay 安裝 | ✅（Linux 端解開） |
| HoYoPlay 介面、公告、網路 | ✅ |
| 遊戲下載到其他硬碟 | ✅ |
| 遊戲啟動、登入、遊玩 | ✅ |
| 過場動畫後不卡住 | ✅（原生 Wayland） |
| 遊戲內中文輸入（fcitx5） | ✅ |
| 輸入法候選框 | ⚠️ 全螢幕時不顯示；視窗模式下固定在左上角（見〈[已知限制](#已知限制)〉） |
| HoYoPlay 無黑邊 | ✅（Hyprland 尺寸規則） |

## 解除安裝

```bash
~/Games/PetitPlanet/petitplanet.sh kill
rm -rf ~/Games/PetitPlanet                 # 環境
rm -rf /mnt/data/Games/PetitPlanet         # 遊戲本體（確認路徑！）
rm -f ~/.local/share/applications/petitplanet.desktop \
      ~/.local/share/icons/hicolor/256x256/apps/petitplanet.png
# Hyprland：刪掉 ~/.config/hypr/petitplanet.lua 和 hyprland.lua 裡的 require 那一行
```

`~/.local/share/umu` 是所有 umu 遊戲共用的，沒有其他 umu 遊戲時才刪。

## 免責聲明

本專案與 miHoYo / HoYoverse / COGNOSPHERE 無關，只提供在 Linux 上執行官方 Windows 用戶端的設定腳本，不包含、也不修改任何遊戲檔案。在非官方支援的平台上遊玩，帳號風險請自行評估。

## 授權

本 repo 的腳本和文件以 [MIT](LICENSE) 授權釋出，沒有引用別人的程式碼。

以下都不包含在 repo 裡，由 `setup.sh` 從官方來源下載，或由你自己提供，各自依原本的授權使用：

- [umu-launcher](https://github.com/Open-Wine-Components/umu-launcher)（GPL-3.0）
- [GE-Proton](https://github.com/GloriousEggroll/proton-ge-custom)（各元件依其授權）
- Steam Linux Runtime（由 umu 下載）
- HoYoPlay 和《星布谷地》遊戲本體（米哈遊的專有軟體）

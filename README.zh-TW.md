[简体中文](README.md) · **繁體中文** · [English](README.en.md) · [日本語](README.ja.md)

# 在 Linux 上用 Proton 遊玩《星布谷地》（Petit Planet）

> [!NOTE]
> - 僅適用於 **Linux**。Steam 為選用，想用手把可參考[透過 Steam Input 使用手把](#透過-steam-input-使用手把)；Windows 直接安裝官方版本即可。
> - 與米哈遊無關，本 repo 不包含任何遊戲檔案。
> - 目前僅在 **Arch Linux（Omarchy）+ Hyprland（Wayland）+ NVIDIA RTX 3070** 實測，GNOME／KDE 與 AMD／Intel 顯卡未測試；`hypr/petitplanet.lua` 僅適用於 Hyprland。

用 **umu-launcher + 固定版本 GE-Proton** 執行 HoYoPlay 與《星布谷地》，可以獨立啟動，也可以從 Steam 收藏庫啟動。執行環境與遊戲本體預設統一放在 `~/Games/PetitPlanet`，預設開啟原生 Wayland（避開 NVIDIA + XWayland 過場動畫凍結）並支援 fcitx5 中文輸入。

## 快速開始

<details>
<summary>懶得自己裝？把這段提示詞貼給 AI 代理（Claude Code、Codex 等）</summary>

AI 代理需要能在你的電腦上執行指令。官方安裝檔請先自己從官網下載，代理只負責後面的步驟：

```text
請依照 https://github.com/TW527E/petitplanet-linux-proton 的 README，在這台 Linux 電腦上幫我安裝《星布谷地》的 Proton 環境。

1. 先讀完 README，確認系統是 x86_64、有 Vulkan 驅動，家目錄所在硬碟至少有 1.5 GB、遊戲目錄至少有 50 GB 空間。
2. 依 README 安裝相依套件。需要 sudo 的指令先列出來，等我同意再執行。
3. 把 repo clone 到 ~/Projects/petitplanet-linux-proton。
4. 在 ~/Downloads 找 PetitPlanet_install_*.exe。找不到就停下來問我，不要從其他來源下載。
5. 問我遊戲要不要放在其他硬碟（--game-dir），再以一般使用者執行 setup.sh，絕對不要用 sudo 執行 setup.sh。
6. 如果我用 Hyprland，依 README 第 3 步加入視窗規則，scale 讀 hyprctl monitors 的值，改完執行 hyprctl reload && hyprctl configerrors。
7. 執行 ~/Games/PetitPlanet/petitplanet.sh info 確認環境，最後告訴我執行過哪些指令、哪些用了 sudo，以及接下來要在 HoYoPlay 裡點什麼。
```

</details>

### 1. 準備相依套件、安裝檔與 repo

需要 x86_64 Linux + Vulkan 驅動，預留約 1.5 GB（環境）+ 50 GB（遊戲）空間。可選裝 `pigz` 加速解壓、`imagemagick` 產生選單圖示：

```bash
# Arch / Omarchy
sudo pacman -S --needed curl tar 7zip python imagemagick pigz
```

先從《星布谷地》官網下載 Windows 安裝檔（如 `PetitPlanet_install_ua_xxxxxxxx.exe`）放到 `~/Downloads`，接著 clone 本 repo：

```bash
git clone https://github.com/TW527E/petitplanet-linux-proton.git ~/Projects/petitplanet-linux-proton
cd ~/Projects/petitplanet-linux-proton
```

### 2. 執行 `setup.sh`

以**一般使用者**執行（**不要加 `sudo`**，否則 `$HOME` 會變成 `/root` 導致裝到 `/root/Games/PetitPlanet`；腳本預設會提示並中止，確實需要以 root 執行才需傳 `--allow-root`）：

```bash
./setup.sh --installer ~/Downloads/PetitPlanet_install_ua_xxxxxxxx.exe
```

預設會將環境與遊戲本體統一放在 `~/Games/PetitPlanet`。首次執行時 umu 會下載約 300 MB 的 Steam Linux Runtime，等待幾分鐘即可。

<details>
<summary>選用：將遊戲本體放到另一顆硬碟（<code>--game-dir</code>）或其他參數</summary>

若想把數十 GB 遊戲本體改放到其他 Linux 分區（ext4 / btrfs / xfs；不要用 NTFS / exFAT），先確認硬碟已掛載且目前使用者可寫——若掛載點屬 root，先授權再以**一般使用者**執行 `setup.sh`：

```bash
sudo mkdir -p /path/to/your/drive/PetitPlanet
sudo chown "$USER:$USER" /path/to/your/drive/PetitPlanet

./setup.sh --installer ~/Downloads/PetitPlanet_install_ua_xxxxxxxx.exe \
           --game-dir /path/to/your/drive/PetitPlanet
```

其他參數：`--home <dir>`（預設 `~/Games/PetitPlanet`）、`--proton <tag>`（預設 `GE-Proton11-16`）、`--no-desktop`、`--no-install`、`--allow-root`。

</details>

### 3. 加入 Hyprland 視窗規則（僅 Hyprland 需要）

HoYoPlay 是固定 1280×720 的 CEF 視窗，平鋪會被拉黑，原生 Wayland 下底部還會多出 30 px 黑邊。複製規則後**先修改 `petitplanet.lua` 開頭的 `scale`**（對應 `hyprctl monitors` 的縮放，未縮放填 `1`）：

```bash
cp hypr/petitplanet.lua ~/.config/hypr/petitplanet.lua
echo 'require("hypr.petitplanet")' >> ~/.config/hypr/hyprland.lua
# 修改 ~/.config/hypr/petitplanet.lua 的 scale 後再重新載入
hyprctl reload && hyprctl configerrors
```

舊版 `hyprland.conf` 大致對應 `windowrule = float, center, class:^(hyp\.exe|steam_app_[0-9]+)$, title:^(Dialog - )?HoYoPlay$` 與 `windowrule = size 1024 576, class:^(hyp\.exe|steam_app_[0-9]+)$, title:^(HoYoPlay)$`（依螢幕縮放調整尺寸）。

### 4. 啟動並下載遊戲

從應用程式選單點擊「星布谷地」，或執行：

```bash
~/Games/PetitPlanet/petitplanet.sh
```

點擊 **取得遊戲（Get Game）**，**保持預設路徑**（`C:\Program Files\HoYoPlay\games\Petit Planet Game`）不要更動——該目錄已自動符號連結到遊戲目錄（預設 `~/Games/PetitPlanet/games` 或你指定的 `--game-dir`），剩餘空間也會依實際硬碟顯示。下載完成後點 **開始遊戲（Start Game）** 即可。

> 啟動記錄出現反作弊驅動 `initDriver Failed` 屬 Wine 正常現象（原神亦同），不影響遊玩。

## 透過 Steam Input 使用手把

Steam Input 可以把手把操作對應到鍵盤和滑鼠。從 Steam 啟動時仍沿用原本的 GE-Proton、prefix 和遊戲檔案，更新由 HoYoPlay 處理。

> [!IMPORTANT]
> - **從 Steam 啟動時，遊戲會改用 XWayland，而不是原生 Wayland。** Steam 只有在看到遊戲視窗取得焦點時才會套用捷徑的手把配置，但它看不到原生 Wayland 視窗。在原生 Wayland 下，手把會一直停在桌面配置，在遊戲裡沒有反應。`petitplanet.sh` 會自動偵測是否從 Steam 啟動並切換。
> - 部分 NVIDIA 環境可能會再次遇到過場動畫後凍結，切換一下 workspace 即可恢復。如果仍想強制使用原生 Wayland，可在啟動選項填入 `PETIT_WAYLAND=1 %command%`，但手把在遊戲中就會失效。

若已安裝舊版，先執行 `~/Games/PetitPlanet/petitplanet.sh update` 更新啟動腳本。Hyprland 使用者請同步複製第 3 步的新視窗規則，保留自己的 `scale` 設定。

1. 完全結束 HoYoPlay（含系統匣），接上手把。在 Steam 的「遊戲」選單選擇「新增非 Steam 遊戲至我的收藏庫」。
2. 瀏覽並選取安裝後的 `~/Games/PetitPlanet/petitplanet.sh`，點擊「新增所選程式」。看不到隱藏資料夾時，可以直接輸入路徑。
3. 在新出現的捷徑上按右鍵，開啟「內容」。將名稱改為 `Petit Planet`，啟動選項留空。請勿強制使用 Steam Play 相容性工具，腳本已負責啟動 Proton。Steam Input 不需要 Steam 覆蓋介面（Overlay）。
4. 在「控制器」啟用 Steam Input。在控制器配置中開啟「範本」，選擇「鍵盤（WASD）與滑鼠」，再依習慣調整按鍵。搜尋遊戲名稱時列出的只是掛著捷徑名稱的同一批內建範本。
5. 從 Steam 按「開始遊戲」，再於 HoYoPlay 點擊「開始遊戲」。結束遊戲後若 Steam 仍顯示執行中，請一併退出系統匣中的 HoYoPlay。

之後要調整配置，可以點收藏庫遊戲頁面上的手把圖示。它會開啟獨立視窗，遊戲執行中也能修改。

## 日常使用與快速更新

```bash
P=~/Games/PetitPlanet/petitplanet.sh
$P                    # 啟動 HoYoPlay
$P update             # 一鍵拉取 repo 更新並同步啟動器與鎖定版本（不影響已下載遊戲）
$P info               # 查看路徑、版本與 Wayland/IME 狀態
$P kill               # 結束此 prefix 內所有程序（卡住時用）
$P install [exe]      # 重新安裝／修復 HoYoPlay
$P run <exe>          # 在同一 prefix 執行其他 exe
$P tricks <verb>      # 安裝 winetricks 元件
$P trace              # 記錄 Wine 焦點／視窗日誌並啟動
```

- **快速更新 repo**：直接執行 `~/Games/PetitPlanet/petitplanet.sh update`（或在 repo 目錄執行 `git pull && ./setup.sh --update`）。更新會自動保留已設定的 `PETIT_GAME_DIR`，未更換 runtime 版本時不到 1 秒即可完成。
- **臨時環境變數**：`PETIT_WAYLAND=0` 切回 XWayland、`WAYLANDDRV_IME=0` 關閉輸入法整合、`UMU_LOG=debug` / `PROTON_LOG=1` 輸出除錯日誌到 `logs/`；`PETIT_GAME_DIR` / `PETIT_PROTON` 可臨時覆蓋 `petitplanet.env`。

## 目錄結構

```text
~/Games/PetitPlanet/              ← PETIT_HOME（預設統一存放於此）
├── petitplanet.sh                ← 啟動器
├── petitplanet.env               ← 路徑與版本設定（可手動編輯）
├── installer/HoYoPlay_install.exe
├── runtime/
│   ├── umu/umu-run               ← 固定版本 umu-launcher
│   └── GE-Proton11-16-x86_64/    ← 固定版本 GE-Proton
├── prefix/                       ← 專屬 Wine prefix
│   └── drive_c/Program Files/HoYoPlay/
│       └── games → ~/Games/PetitPlanet/games
├── games/                        ← PETIT_GAME_DIR（可用 --game-dir 改到其他硬碟）
└── logs/                         ← Proton 記錄檔
```

外部僅共用 `~/.local/share/umu/steamrt4`（約 300 MB，Steam Linux Runtime）。

## 常見問題

| 症狀 | 原因 | 解決方式 |
|---|---|---|
| 安裝提示 `Failed to unzip file` | 官方安裝程式在 Wine 下解壓失敗 | 使用 `petitplanet.sh install`（`setup.sh` 預設已採用） |
| HoYoPlay 只畫上半部／底部多黑邊 | 視窗被平鋪，或 Wayland 下多出 30 px 標題列區 | 加入第 3 步 Hyprland 規則、確認 `scale` 並重開 HoYoPlay |
| 點擊「開始遊戲」幾秒後閃退，崩潰記錄顯示 `GetGfxDevicePtr() returns nullptr` | 由 `umu.exe` 啟動時，保護模組（`mhypbase.dll`）會崩潰 | 執行 `petitplanet.sh update` 更新啟動腳本（已設定 `UMU_USE_STEAM=1`） |
| 過場動畫結束後畫面凍結，切 workspace 恢復 | 跑在 XWayland 下 | 執行 `petitplanet.sh info` 確認顯示 `native`（未設 `PETIT_WAYLAND=0` 且在 Wayland 工作階段中）。從 Steam 啟動時會刻意改用 XWayland，見[透過 Steam Input 使用手把](#透過-steam-input-使用手把) |
| 遊戲內打不出中文 | IME 未開啟或 fcitx5 未執行 | 確認 `petitplanet.sh info` 顯示 `IME=1` 且 fcitx5 執行中 |
| 看不到輸入法候選框，或固定在左上角 | Hyprland 全螢幕不繪 IME 彈窗；遊戲不回報游標座標 | 見下方[已知限制](#已知限制) |
| 安裝路徑選不到其他硬碟 | Wine 對話框無法選空資料夾 | 保持預設路徑，用 `setup.sh --game-dir` 符號連結即可 |
| 提示 `warning: …games is a real directory` | 之前直接裝進 C 槽 | 把 `…/HoYoPlay/games` 內容移到 `PETIT_GAME_DIR`，刪掉空目錄後重啟 |
| 首次啟動很久沒視窗 | umu 正在下載 Steam Linux Runtime | 等待下載完成，或查看終端機／`logs/` |
| 卡住打不開 | Wine 背景程序殘留 | 執行 `petitplanet.sh kill` |

排查凍結可用 `tools/freeze-recorder.sh`（需 `socat` 與 `jq`，記錄 Hyprland 事件與每秒 GPU 使用率到 `logs/freeze-*.log`）或 `petitplanet.sh trace`。

## 已知限制

**輸入法候選框**：遊戲內可正常用 fcitx5 輸入中文，但全螢幕下看不到候選框（Hyprland 全螢幕不繪製 IME 彈窗，[Hyprland #5399](https://github.com/hyprwm/Hyprland/issues/5399)），視窗模式下則會固定在左上角（`PROTON_LOG=+imm` 確認遊戲未呼叫 `ImmSetCompositionWindow` / `ImmSetCandidateWindow` 回報座標）。目前建議全螢幕盲打選字，遇生僻字再切視窗模式確認。

## 設計筆記

- **umu-launcher + 固定版本 GE-Proton**：無需啟動 Steam 即可跑在 Steam Linux Runtime（pressure-vessel）中，避免 Arch 滾動更新破壞系統 Wine，也不汙染 Steam compatdata。版本均鎖定並驗證 checksum；升級時跑 `setup.sh --proton <tag>` 即可，舊版本留在 `runtime/` 方便隨時回退。
- **Linux 端直接 7z 解壓安裝**：官方安裝程式在 Wine 下外層流程會報 `Failed to unzip file`，但其 `.exe` 本身是標準 7z 容器，由 Linux 端解壓到 `C:\Program Files\HoYoPlay` 並寫入 `HYP_1_0_global\InstallPath` 登錄檔即可，後續仍由 `HYUpdater` 自動更新。
- **符號連結換碟**：Wine 檔案對話框無法選空目錄，直接將 `C:\Program Files\HoYoPlay\games` 連結到 `PETIT_GAME_DIR` 並加入 `PRESSURE_VESSEL_FILESYSTEMS_RW`，HoYoPlay 即可正確識別目標碟剩餘空間。
- **預設啟用原生 Wayland**：實測 NVIDIA + XWayland 下過場動畫結束後會頻繁卡住（GPU 使用率直接掉到 0%，切 workspace 才跳回 37%），改用 `PROTON_ENABLE_WAYLAND=1` 後完全消失；同時自動啟用 `WAYLANDDRV_IME=1`。

| 項目 | 原生 Wayland（預設） | XWayland（`PETIT_WAYLAND=0`） |
|---|---|---|
| 過場動畫後凍結 | 未再發生 | 幾乎每次發生，需切 workspace 恢復 |
| 遊戲內中文輸入 | fcitx5 開箱可用（`WAYLANDDRV_IME=1`） | 需另設 XIM（未測） |
| HoYoPlay 底部黑邊 | 有（第 3 步規則修正） | 無 |

## 實測環境與解除安裝

**實測環境**：Arch Linux（Omarchy）· Hyprland 0.57（Wayland）· RTX 3070（NVIDIA 620.73）· 2560×1440（1.25×）· GE-Proton11-16 · umu-launcher 1.4.4 · HoYoPlay 1.20.1.392 · fcitx5。

**解除安裝**（刪除前請確認路徑）：

```bash
~/Games/PetitPlanet/petitplanet.sh kill
rm -rf ~/Games/PetitPlanet                  # 環境與預設遊戲目錄
# 若安裝時用 --game-dir 指定了其他硬碟，請另行刪除該目錄
rm -f ~/.local/share/applications/petitplanet.desktop \
      ~/.local/share/icons/hicolor/256x256/apps/petitplanet.png
# Hyprland 使用者一併移除 ~/.config/hypr/petitplanet.lua 與 hyprland.lua 中的 require 行
```

`~/.local/share/umu` 由所有 umu 遊戲共用，確認不再需要時再刪。

## 免責聲明與授權

本專案與 miHoYo / HoYoverse / COGNOSPHERE 無關，僅提供執行官方 Windows 用戶端的腳本，不包含亦不修改任何遊戲檔案；非官方平台遊玩的帳號風險請自行評估。本 repo 腳本與文件以 [MIT](LICENSE) 授權釋出；[umu-launcher](https://github.com/Open-Wine-Components/umu-launcher)（GPL-3.0）、[GE-Proton](https://github.com/GloriousEggroll/proton-ge-custom)、Steam Linux Runtime 及 HoYoPlay／遊戲本體均由官方來源下載，各自依原授權條款使用。

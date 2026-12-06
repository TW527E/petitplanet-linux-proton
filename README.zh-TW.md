[简体中文](README.md) · **繁體中文** · [English](README.en.md) · [日本語](README.ja.md)

# 在 Linux 上用 Proton 玩《星布谷地》（Petit Planet）

> [!NOTE]
> 給 **Linux** 用的，不走 Steam。Windows 直接用官網安裝檔就好
> 跟米哈遊無關，repo 裡沒有任何遊戲檔案
> 我只在 **Arch Linux（Omarchy）+ Hyprland（Wayland）+ NVIDIA RTX 3070** 上測過，GNOME／KDE 跟 AMD／Intel 顯卡都沒碰過。`hypr/petitplanet.lua` 也只有 Hyprland 能用

用 **umu-launcher + GE-Proton** 在 Steam 外面直接跑 HoYoPlay 跟《星布谷地》

我把 Proton、umu 跟 Wine prefix 全塞在同一個資料夾（預設 `~/Games/PetitPlanet`），不跟 Steam 扯上關係，也不跟其他遊戲混用 prefix。umu 跟 GE-Proton 版本都鎖死加上 checksum 驗證，省得哪天滾動更新把好不容易能玩的環境炸掉

遊戲本體可以丟去別顆硬碟，之後更新一樣交給 HoYoPlay 自己跑。預設開了原生 Wayland（winewayland）來閃掉我在 NVIDIA + XWayland 上遇到的過場卡死，遊戲裡用 fcitx5 打中文也能打（實測狀況跟修不了的候選框問題寫在下面）

## 裝完會長怎樣

跑完 `setup.sh` 之後長這樣：

```
~/Games/PetitPlanet/              ← PETIT_HOME（setup.sh 創建）
├── petitplanet.sh                ← 啟動器（從 repo 複製過去）
├── petitplanet.env               ← 路徑設定（遊戲目錄、Proton 版本）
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

唯一留在資料夾外面的是 umu 自己載的 Steam Linux Runtime 容器（`~/.local/share/umu/steamrt4`，約 300 MB），所有 umu 遊戲共用

repo 裡就這幾個東西：`setup.sh` 建環境，`petitplanet.sh` 平常開遊戲，`hypr/petitplanet.lua` 放 Hyprland 視窗規則，`applications/petitplanet.desktop` 是選單範本，`tools/freeze-recorder.sh` 是當初抓過場卡死寫的小工具

## 先看下環境

要 x86_64 Linux、有 Vulkan 驅動。環境本身佔大概 1.5 GB，遊戲本體另外抓個 50 GB 以上比較保險

系統套件要裝 `curl`、`tar`、`7z`（`7zip` 或 `p7zip`）、`python3`，想要選單圖示就多裝一個 `imagemagick`。Arch / Omarchy：

```bash
sudo pacman -S --needed curl tar 7zip python imagemagick
```

還要先去《星布谷地》官網把 Windows 版安裝檔載好（檔名像 `PetitPlanet_install_ua_xxxxxxxx.exe`）

遊戲裡要打中文的話，需要支援 `text-input-v3` 的 Wayland 合成器加輸入法，我自己用 **fcitx5**

## 怎麼裝

### 第一步，抓 repo 跟官方安裝檔

把 repo clone 下來，官網載的安裝檔放 `~/Downloads` 或隨便哪裡都行：

```bash
git clone https://github.com/TW527E/petitplanet-linux-proton.git ~/Projects/petitplanet-linux-proton
cd ~/Projects/petitplanet-linux-proton
```

### 第二步，跑 setup.sh

把安裝檔路徑交給 `setup.sh`，遊戲想放別顆硬碟就順便帶 `--game-dir`：

```bash
./setup.sh --installer ~/Downloads/PetitPlanet_install_ua_xxxxxxxx.exe \
           --game-dir /mnt/data/Games/PetitPlanet
```

不放別顆硬碟的話省略 `--game-dir`，預設會在 `<home>/games`。想改環境路徑用 `--home`（預設 `~/Games/PetitPlanet`），換別版 Proton 用 `--proton`（預設 `GE-Proton11-16`），不要選單項目加 `--no-desktop`，只想先裝 runtime 不裝 HoYoPlay 加 `--no-install`

腳本會自己把 umu-launcher 跟 GE-Proton 載下來驗完 checksum，複製 `petitplanet.sh`、寫好 `petitplanet.env`，建 prefix 後直接從 Linux 端把安裝檔解進 `C:\Program Files\HoYoPlay`，把 `games` 連結指到 `--game-dir`，順手建好「星布谷地」的選單跟圖示

第一次跑 umu 會載大約 300 MB 的 Steam Linux Runtime，卡個幾分鐘正常

### 第三步，加一下 Hyprland 視窗規則

用 Hyprland 的話把規則複製過去重載：

```bash
cp hypr/petitplanet.lua ~/.config/hypr/petitplanet.lua
echo 'require("hypr.petitplanet")' >> ~/.config/hypr/hyprland.lua
hyprctl reload && hyprctl configerrors
```

HoYoPlay 是固定大小的 CEF 視窗，被平鋪拉開會只畫上半部、下面全黑，所以一定要浮動置中。開了原生 Wayland 後視窗底部還會多一條 30 px 的黑邊，這份規則也一併把主視窗鎖成內容大小

**複製完先改檔案最上面的 `scale`**，對齊 `hyprctl monitors` 裡那顆螢幕的縮放比。HoYoPlay 內容固定是 1280×720 實體像素，規則會自己除以 `scale` 算出邏輯大小（像我螢幕縮放 1.25，算出來就是 1024×576；沒縮放填 `1`）

這份規則是 Hyprland 的 Lua 寫法（Omarchy 在用的格式）。用舊版 `hyprland.conf` 的話大概寫成 `windowrule = float, center, class:^(hyp\.exe)$` 跟 `windowrule = size 1024 576, class:^(hyp\.exe)$, title:^(HoYoPlay)$`，不同版本語法有差，自己對一下 Hyprland wiki

### 第四步，開 HoYoPlay 下載遊戲

從應用程式選單點「星布谷地」，或在終端機跑：

```bash
~/Games/PetitPlanet/petitplanet.sh
```

點 **取得遊戲（Get Game）**，條款自己看過勾同意

**安裝路徑不要動**，留預設的 `C:\Program Files\HoYoPlay\games\Petit Planet Game`。這資料夾已經連去 `--game-dir` 了，剩餘空間也會直接讀那顆硬碟，直接點 **開始安裝（Start Installation）** 等它載完

別跑去 Wine 檔案選擇器裡點別的槽。那個視窗要你選「檔案」，空資料夾根本點不起來，繞開連結反而會裝回 C 槽

### 第五步，開玩

載完在 HoYoPlay 點 **開始遊戲（Start Game）**

記錄檔裡會冒出反作弊驅動 `initDriver Failed`，Wine 本來就跑不了 Windows 核心驅動，原神也一樣，不用管它

## 平常怎麼用

平常直接點選單開就好，終端機底下 `petitplanet.sh` 還塞了幾個子指令：

```bash
P=~/Games/PetitPlanet/petitplanet.sh
$P                 # 開 HoYoPlay
$P info            # 看路徑、版本跟 Wayland 模式
$P kill            # 把這個 prefix 的程序全殺掉（卡住時直接清）
$P run some.exe    # 在同一個 prefix 跑別的 exe
$P tricks vcrun2022  # 在這個 prefix 裝 winetricks 元件
$P install         # 重裝／修復 HoYoPlay（不動已載好的遊戲）
$P trace           # 開 Wine 焦點跟視窗事件記錄跑 HoYoPlay
```

臨時想改設定直接塞環境變數：`PETIT_WAYLAND=0` 切回 XWayland、`WAYLANDDRV_IME=0` 關掉輸入法整合、`PETIT_GAME_DIR` 跟 `PETIT_PROTON` 會蓋掉 `petitplanet.env` 裡的設定

要除錯的話前面加 `UMU_LOG=debug` 或 `PROTON_LOG=1`，記錄檔都丟在 `~/Games/PetitPlanet/logs/`

## 為甚麼要這樣搞

### 為甚麼用 umu-launcher 跟鎖死 GE-Proton 版本

[umu-launcher](https://github.com/Open-Wine-Components/umu-launcher) 讓 Proton 跑在 Steam Linux Runtime 容器（pressure-vessel）裡，環境幾乎跟 Steam 一樣，但不用開 Steam，prefix 跟 Proton 版本都自己握在手上。系統 Wine 在 Arch 底下滾動更新一下就變，加成非 Steam 遊戲又會混進 Steam 的 compatdata，獨立放一個資料夾乾脆多了

選 GE-Proton 是因為它多包了遊戲修正跟編解碼器，`umu-run winetricks` 也吃這套。鎖死版本純粹是不想哪天更新完突然進不去遊戲；想升級時重跑 `setup.sh --proton 新版本`，舊的還留在 `runtime/` 裡，翻車就改 `petitplanet.env` 的 `PETIT_PROTON` 切回去

### 為甚麼不直接跑官方安裝程式

我一開始照常跑官方安裝檔，結果 Wine 裡直接跳「Failed to unzip file. Please try again.」

追了一下，安裝程式把內建的 `app.7z` 跟 `7z.exe` 丟進 `%TEMP%` 再叫 7z 解壓，但我在同個 prefix 裡手動拿那支 `7z.exe` 解同個檔案明明就沒事，壓縮檔也沒壞，壞的是安裝程式自己包在外面那層

既然安裝檔 `.exe` 本身就是個 7z 檔（`7z l PetitPlanet_install_*.exe` 直接看得到裡面），乾脆直接在 Linux 端解開丟進 `C:\Program Files\HoYoPlay`，從版本資料夾抄一份 `launcher.exe` 到根目錄，再把 HoYoPlay 認家用的登錄檔 `HKLM\...\Uninstall\HYP_1_0_global\InstallPath` 補進去。裝完跟官方裝的一模一樣，之後照常走 `HYUpdater` 自動更新

### 為甚麼用連結把遊戲放去別顆硬碟

我系統碟塞不下好幾十 GB，本來想把遊戲丟去 `/mnt/data`（一顆 ext4 的 2TB 機械硬碟）。一開始先在 Wine 掛了 `G:` 槽，結果在 HoYoPlay 點 **自訂安裝路徑（Custom installation path）** 跳出來的 Wine 對話框只能選「檔案」，空資料夾死活選不了

乾脆反過來，直接把 HoYoPlay 預設放遊戲的資料夾做成符號連結：

```
C:\Program Files\HoYoPlay\games → /mnt/data/Games/PetitPlanet
```

Wine 會跟著連結走，HoYoPlay 檢查空間就直接看到 1.39 TB 可用空間。`petitplanet.sh` 還會把這條路徑加進 `PRESSURE_VESSEL_FILESYSTEMS_RW` 確保容器寫得進去，每次啟動也會順便檢查連結還在不在

放遊戲那顆硬碟要用 Linux 原生檔案系統（ext4、btrfs、xfs），NTFS／exFAT 在 Proton 下很容易因為大小寫跟權限出事。機械硬碟（HDD）確定能玩，只是過圖讀取比 SSD 慢一點，能接受就無所謂

### 為甚麼預設走原生 Wayland

原本用 Proton 預設的 XWayland 進遊戲完全能玩，但過場動畫一結束畫面幾乎必卡死，要切去別的 workspace 再切回來才動

我寫了 `tools/freeze-recorder.sh` 掛在背景錄，又開 `petitplanet.sh trace` 看 Wine 內部事件，抓到一次很乾淨的現場：卡住那 15 秒裡遊戲沒當、視窗也沒失焦，但 **GPU 使用率直接掉成 0%**，畫面釘死在最後一格；一換 workspace 切走再切回來，視窗隱藏又顯示，GPU 瞬間跳回 37%

卡死點在 DXVK 透過 XWayland 送畫面那一段（我這台是 NVIDIA 驅動）。打開原生 Wayland（`PROTON_ENABLE_WAYLAND=1`）讓 Wine 直接把畫面交給 Hyprland 後，原本 30 秒內卡好幾次，換過來連續玩也沒再卡過，過場動畫直接順過

Proton 沒預設開 Wayland 是因為 winewayland 還算新，像輸入法要自己開、部分啟動器視窗尺寸還會算歪，多數遊戲走 XWayland 沒事就不用動。這邊剛好撞上 NVIDIA + XWayland 的坑，就反過來預設開 Wayland，真不合就用 `PETIT_WAYLAND=0` 切回去

兩種模式在我這台機器上的差別：

| 項目 | 原生 Wayland（預設） | XWayland（`PETIT_WAYLAND=0`） |
|---|---|---|
| 過場動畫後畫面卡死 | 沒再出現過 | 幾乎必卡，要切 workspace 才好 |
| 遊戲內打中文 | fcitx5 直接能打（開 `WAYLANDDRV_IME=1`） | 要另外設 XIM（沒測） |
| 輸入法候選框 | 全螢幕看不到，視窗模式釘在左上角 | 沒測 |
| HoYoPlay 底部黑邊 | 有，靠第三步的規則裁掉 | 沒有 |
| 右下角公告彈窗黑框 | 沒確認 | 有 |

原生 Wayland 帶來的兩個毛病我都順手解了：winewayland 的 `zwp_text_input_v3` 預設關著，啟動器會自動設 `WAYLANDDRV_IME=1` 打開讓 fcitx5 能打字；HoYoPlay 底部多出來那 30 px 沒畫的標題列黑邊，靠第三步的尺寸規則鎖掉

## 踩過的坑

| 症狀 | 原因 | 解法 |
|---|---|---|
| 安裝程式跳「Failed to unzip file」 | 官方安裝程式在 Wine 下解壓失敗 | 改用 `petitplanet.sh install`（`setup.sh` 預設就用這個） |
| HoYoPlay 只畫上半部、下半部全黑 | 視窗被平鋪拉開 | 加[第三步](#第三步加一下-hyprland-視窗規則)的浮動規則，重開 HoYoPlay（只對新視窗生效） |
| HoYoPlay 底部多一條黑邊 | 原生 Wayland 下視窗比內容高 30 px | 加[第三步](#第三步加一下-hyprland-視窗規則)的規則，確認 `scale` 跟螢幕一致 |
| 過場動畫完畫面卡死，切 workspace 才好 | 跑在 XWayland 上 | 跑 `petitplanet.sh info` 看是不是 `native`；顯示 XWayland 就查有沒有設到 `PETIT_WAYLAND=0` 或在 Wayland 外啟動 |
| 看不到輸入法候選框，或黏在左上角 | Hyprland 全螢幕不畫 IME 彈窗；遊戲沒回報輸入框座標 | 修不了，看下面[修不了的已知問題](#修不了的已知問題) |
| 遊戲裡打不出中文 | IME 沒開，或 fcitx5 沒跑 | 確認 `petitplanet.sh info` 顯示 `IME=1` 且 fcitx5 在跑；XWayland 要另外設 XIM |
| 右下角公告彈窗有黑框 | XWayland 下 Wine 不支援逐像素透明 | 不影響玩，點右上 ✕ 關掉 |
| 安裝路徑選不到別顆硬碟 | Wine 檔案對話框選不了空資料夾 | 不要選，留預設路徑，看[為甚麼用連結把遊戲放去別顆硬碟](#為甚麼用連結把遊戲放去別顆硬碟) |
| 啟動噴 `warning: …games is a real directory` | 之前用預設路徑裝進 C 槽了 | 把 `…/HoYoPlay/games` 裡的東西搬去 `PETIT_GAME_DIR`，刪掉空的 `games` 再重開就會自動建連結 |
| 第一次啟動卡很久沒畫面 | umu 在載 Steam Linux Runtime | 等它載完，看 `logs/` 或終端機輸出 |
| 卡死重開不了 | Wine 程序沒退乾淨 | 跑 `petitplanet.sh kill` 全砍掉 |

想自己抓畫面卡死的話可以直接跑 repo 裡的記錄器：

```bash
tools/freeze-recorder.sh          # 放著跑，重現卡住後按 Ctrl+C
```

要裝 `socat` 跟 `jq`，會把 Hyprland 事件加上每秒的視窗狀態、CPU 跟 NVIDIA GPU 使用率（`nvidia-smi`）寫進 `~/Games/PetitPlanet/logs/freeze-*.log`。要追 Wine 焦點事件用 `petitplanet.sh trace` 開

## 修不了的已知問題

唯一煩人但外面修不了的是 **輸入法候選框**：中文能正常打進去，但全螢幕下候選框完全不顯示，切視窗模式又會釘死在遊戲視窗最左上角

全螢幕看不到是 Hyprland 的老問題，原生 Wayland 下候選框是 fcitx5 的彈窗，Hyprland 在視窗全螢幕時不會畫它（[Hyprland #5399](https://github.com/hyprwm/Hyprland/issues/5399)）。我試過把視窗改成「Hyprland 當它最大化、遊戲以為自己全螢幕」，候選框確實跑出來了，但遊戲畫面被切掉一塊根本沒法好好玩，最後還是切回真全螢幕

視窗模式釘在左上角則是遊戲自己的鍋。我開 `PROTON_LOG=+imm` 錄了一次打字，裡面記了 26 次組字更新，但遊戲一次都沒呼叫過 `ImmSetCompositionWindow` 或 `ImmSetCandidateWindow` 告訴系統輸入框在哪，Wine 沒座標可傳，候選框只能丟在 `(0, 0)`

現在我就是全螢幕直接盲打、靠空白鍵跟數字鍵選字，真遇到生僻字要看候選框再暫時切一下視窗模式

## 我這邊的實測結果

實測機器：**Arch Linux（Omarchy）+ Hyprland 0.57（Wayland）+ RTX 3070（NVIDIA 620.73）+ 2560×1440（縮放 1.25）+ GE-Proton11-16 + umu-launcher 1.4.4 + HoYoPlay 1.20.1.392 + fcitx5**

Linux 端解壓裝 HoYoPlay、介面公告連線、遊戲載去別顆硬碟、進遊戲登入遊玩、原生 Wayland 過場不卡死、遊戲內 fcitx5 打中文、Hyprland 規則消掉 HoYoPlay 黑邊，這幾項都實機跑過沒問題

剩下的遺憾就是上面講的輸入法候選框

## 不想玩了怎麼刪

先殺程序再刪資料夾，刪遊戲目錄前記得看清楚路徑：

```bash
~/Games/PetitPlanet/petitplanet.sh kill
rm -rf ~/Games/PetitPlanet                 # 環境資料夾
rm -rf /mnt/data/Games/PetitPlanet         # 遊戲本體（確認路徑再按 Enter！）
rm -f ~/.local/share/applications/petitplanet.desktop \
      ~/.local/share/icons/hicolor/256x256/apps/petitplanet.png
# Hyprland：刪掉 ~/.config/hypr/petitplanet.lua 跟 hyprland.lua 裡那行 require
```

`~/.local/share/umu` 是所有 umu 遊戲共用的，沒在玩其他 umu 遊戲再刪

## 免責聲明

這 repo 跟 miHoYo / HoYoverse / COGNOSPHERE 毫無關係，單純只放了在 Linux 跑官方 Windows 用戶端的腳本，沒包也沒改任何遊戲檔案。在非官方平台玩遊戲，帳號風險請自己扛

## 授權

repo 裡的腳本跟文件走 [MIT](LICENSE) 授權，沒有引用別人的程式碼

以下都不在 repo 內，由 `setup.sh` 從官方載下來或你自己準備，各自照原授權使用：

- [umu-launcher](https://github.com/Open-Wine-Components/umu-launcher)（GPL-3.0）
- [GE-Proton](https://github.com/GloriousEggroll/proton-ge-custom)（各元件依其授權）
- Steam Linux Runtime（由 umu 下載）
- HoYoPlay 與《星布谷地》遊戲本體（米哈遊專有軟體）

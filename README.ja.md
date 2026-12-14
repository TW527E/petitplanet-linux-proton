[简体中文](README.md) · [繁體中文](README.zh-TW.md) · [English](README.en.md) · **日本語**

# Linux で Proton を使って『星布谷地』（Petit Planet）を遊ぶ

> [!NOTE]
> - **Linux 専用**です。Steam は任意で、コントローラーを使う場合は[Steam 入力でコントローラーを使う](#steam-入力でコントローラーを使う)をご覧ください。Windows では公式インストーラをそのまま使ってください。
> - miHoYo とは無関係で、ゲームファイルは含まれていません。
> - 実機確認済みは **Arch Linux（Omarchy）+ Hyprland（Wayland）+ NVIDIA RTX 3070** のみです。GNOME／KDE や AMD／Intel GPU は未確認で、`hypr/petitplanet.lua` も Hyprland 専用です。

**umu-launcher + バージョン固定の GE-Proton** で HoYoPlay と『星布谷地』を動かします。単独でも Steam ライブラリからでも起動できます。実行環境もゲーム本体も既定では `~/Games/PetitPlanet` にまとまり、ネイティブ Wayland（NVIDIA + XWayland のムービー後フリーズ回避）と fcitx5 入力に対応しています。

## クイックスタート

<details>
<summary>AI エージェントに任せたい場合は、このプロンプトを Claude Code や Codex などに貼り付けてください</summary>

エージェントがお使いの PC でコマンドを実行できる必要があります。公式インストーラは先に公式サイトからご自身でダウンロードしてください。残りの手順はエージェントが行います：

```text
https://github.com/TW527E/petitplanet-linux-proton の README に従って、この Linux PC に『星布谷地』の Proton 環境をインストールしてください。

1. まず README を最後まで読み、x86_64 で Vulkan ドライバがあること、ホームディレクトリのドライブに 1.5 GB 以上、ゲームの保存先に 50 GB 以上の空きがあることを確認してください。
2. README に従って依存パッケージをインストールしてください。sudo が必要なコマンドは先に一覧で示し、私の許可を得てから実行してください。
3. リポジトリを ~/Projects/petitplanet-linux-proton に clone してください。
4. ~/Downloads から PetitPlanet_install_*.exe を探してください。見つからなければ止めて私に聞いてください。他の入手先からはダウンロードしないでください。
5. ゲームを別ドライブに置くか（--game-dir）を私に確認してから、一般ユーザーとして setup.sh を実行してください。setup.sh は絶対に sudo で実行しないでください。
6. Hyprland を使っている場合は README のステップ 3 に従ってウィンドウルールを追加し、scale は hyprctl monitors の値に合わせ、最後に hyprctl reload && hyprctl configerrors を実行してください。
7. ~/Games/PetitPlanet/petitplanet.sh info で環境を確認し、実行したコマンド、sudo を使ったコマンド、HoYoPlay で次に何をクリックすればよいかを教えてください。
```

</details>

### 1. 依存パッケージ・インストーラ・リポジトリの用意

x86_64 Linux + Vulkan ドライバ、空き容量 約 1.5 GB（環境）+ 50 GB 以上（ゲーム本体）が必要です。`pigz`（高速展開）と `imagemagick`（メニューアイコン生成）は任意です。

```bash
# Arch / Omarchy
sudo pacman -S --needed curl tar 7zip python imagemagick pigz
```

公式サイトから Windows 版インストーラ（`PetitPlanet_install_ua_xxxxxxxx.exe` など）を `~/Downloads` にダウンロードし、リポジトリを clone します。

```bash
git clone https://github.com/TW527E/petitplanet-linux-proton.git ~/Projects/petitplanet-linux-proton
cd ~/Projects/petitplanet-linux-proton
```

### 2. `setup.sh` を実行

**通常ユーザーのまま**実行します（**`sudo` は付けないでください**。root 実行だと `HOME=/root` になり `/root/Games/PetitPlanet` に入ります。既定では警告を出して停止し、意図的に root 実行する場合のみ `--allow-root` を付けます）。

```bash
./setup.sh --installer ~/Downloads/PetitPlanet_install_ua_xxxxxxxx.exe
```

既定では環境もゲーム本体も `~/Games/PetitPlanet` にまとまります。初回は umu が約 300 MB の Steam Linux Runtime をダウンロードするため、数分待つのが正常です。

<details>
<summary>任意：ゲーム本体を別ドライブに置く（<code>--game-dir</code>）やその他のオプション</summary>

数十 GB のゲーム本体を別の Linux パーティション（ext4 / btrfs / xfs。NTFS / exFAT は非推奨）に置く場合は、マウント済みかつ通常ユーザーで書き込めることを確認します。マウント先が root 所有なら先に所有権を移してから、`sudo` なしで `setup.sh` を実行します。

```bash
sudo mkdir -p /path/to/your/drive/PetitPlanet
sudo chown "$USER:$USER" /path/to/your/drive/PetitPlanet

./setup.sh --installer ~/Downloads/PetitPlanet_install_ua_xxxxxxxx.exe \
           --game-dir /path/to/your/drive/PetitPlanet
```

他のオプション：`--home <dir>`（既定 `~/Games/PetitPlanet`）、`--proton <tag>`（既定 `GE-Proton11-16`）、`--no-desktop`、`--no-install`、`--allow-root`。

</details>

### 3. Hyprland のウィンドウルールを追加（Hyprland のみ）

HoYoPlay は 1280×720 固定の CEF ウィンドウで、タイル表示すると描画が崩れ、ネイティブ Wayland では下部に 30 px の黒い帯が出ます。コピー後、**`petitplanet.lua` 冒頭の `scale` を `hyprctl monitors` に合わせて変更**してください（等倍なら `1`）。

```bash
cp hypr/petitplanet.lua ~/.config/hypr/petitplanet.lua
echo 'require("hypr.petitplanet")' >> ~/.config/hypr/hyprland.lua
# ~/.config/hypr/petitplanet.lua の scale を編集してからリロード
hyprctl reload && hyprctl configerrors
```

旧来の `hyprland.conf` ではおおよそ `windowrule = float, center, class:^(hyp\.exe|steam_app_[0-9]+)$, title:^(Dialog - )?HoYoPlay$` と `windowrule = size 1024 576, class:^(hyp\.exe|steam_app_[0-9]+)$, title:^(HoYoPlay)$` に相当します（モニター倍率に合わせて調整）。

### 4. 起動してゲームをダウンロード

アプリメニューから「星布谷地」を開くか、次を実行します。

```bash
~/Games/PetitPlanet/petitplanet.sh
```

**ゲームを入手（Get Game）** を押し、**インストール先は既定のまま**（`C:\Program Files\HoYoPlay\games\Petit Planet Game`）にしてください。すでにゲームディレクトリ（既定 `~/Games/PetitPlanet/games` または `--game-dir`）へシンボリックリンクされており、空き容量もそのまま正しく認識されます。完了後 **ゲーム開始（Start Game）** で遊べます。

> ログに出るアンチチート失敗（`initDriver Failed` など）は Wine では正常で（原神と同様）、プレイに支障ありません。

## Steam 入力でコントローラーを使う

Steam 入力（Steam Input）でキーボードとマウスの操作をコントローラーに割り当てられます。Steam から起動しても GE-Proton、prefix、ゲームファイルは共通で、更新は引き続き HoYoPlay が行います。

> [!IMPORTANT]
> - **Steam から起動すると、ゲームはネイティブ Wayland ではなく XWayland で動きます。** Steam はゲームウィンドウにフォーカスがあると認識したときだけショートカットのコントローラーレイアウトを適用しますが、ネイティブ Wayland のウィンドウは認識できません。ネイティブ Wayland のままだとデスクトップレイアウトから切り替わらず、ゲーム内でコントローラーが反応しません。`petitplanet.sh` が Steam からの起動を検出して自動で切り替えます。
> - NVIDIA 環境ではムービー後のフリーズが再発することがあります。ワークスペースを切り替えて戻ると復帰します。それでもネイティブ Wayland を使いたい場合は起動オプションに `PETIT_WAYLAND=1 %command%` を入力してください。ただしゲーム内でコントローラーは効かなくなります。

旧版をお使いの場合は、まず `~/Games/PetitPlanet/petitplanet.sh update` で起動スクリプトを更新してください。Hyprland ではステップ 3 の新しいウィンドウルールもコピーし、`scale` はご自分の設定を引き継いでください。

1. タスクトレイの HoYoPlay も含めて完全に終了し、コントローラーを接続します。Steam の「ゲーム」から「非 Steam ゲームをマイライブラリに追加」を選びます。
2. インストール先の `~/Games/PetitPlanet/petitplanet.sh` を選び、「選択したプログラムを追加」を押します。隠しフォルダが表示されない場合はパスを直接入力してください。
3. 追加されたショートカットを右クリックして「プロパティ」を開き、名前を `Petit Planet` に変え、起動オプションは空欄のままにします。スクリプトが Proton を起動するので、Steam Play の互換ツールは強制しないでください。Steam 入力に Steam オーバーレイは不要です。
4. 「コントローラー」で Steam 入力を有効にし、コントローラーレイアウトの「テンプレート」から「キーボード（WASD）とマウス」を選んで、ボタンを好みに調整します。ゲーム名で検索しても、ショートカット名の付いた同じ組み込みテンプレートが並ぶだけです。
5. Steam で「プレイ」、HoYoPlay で「ゲーム開始」を押します。ゲームを終了しても Steam に「実行中」と表示される場合は、タスクトレイから HoYoPlay も終了してください。

あとからレイアウトを変える場合は、ライブラリのゲームページにあるコントローラーアイコンから開けます。別ウィンドウで開くので、ゲーム起動中でも変更できます。

## 普段の使い方と高速アップデート

```bash
P=~/Games/PetitPlanet/petitplanet.sh
$P                    # HoYoPlay を起動
$P update             # リポジトリを更新しランチャー／ランタイムを同期（ゲーム本体は保持）
$P info               # パス・バージョン・Wayland/IME 状態を表示
$P kill               # 固まったときに prefix 内のプロセスを全終了
$P install [exe]      # HoYoPlay の再インストール／修復
$P run <exe>          # 同じ prefix で別の exe を実行
$P tricks <verb>      # winetricks コンポーネントを導入
$P trace              # Wine のフォーカス／ウィンドウログ付きで起動
```

- **リポジトリの高速アップデート**：`~/Games/PetitPlanet/petitplanet.sh update`（またはリポジトリ内で `git pull && ./setup.sh --update`）。既存の `PETIT_GAME_DIR` を保持したまま更新し、ランタイムのバージョン変更がなければ 1 秒未満で完了します。
- **環境変数での一時上書き**：`PETIT_WAYLAND=0` で XWayland へ切替、`WAYLANDDRV_IME=0` で IME 連携オフ、`UMU_LOG=debug` / `PROTON_LOG=1` で `logs/` にデバッグ出力、`PETIT_GAME_DIR` / `PETIT_PROTON` で `petitplanet.env` を上書き可能。

## フォルダ構成

```text
~/Games/PetitPlanet/              ← PETIT_HOME（既定ではここに集約）
├── petitplanet.sh                ← ランチャー
├── petitplanet.env               ← パス／バージョン設定（手動編集可）
├── installer/HoYoPlay_install.exe
├── runtime/
│   ├── umu/umu-run               ← 固定版 umu-launcher
│   └── GE-Proton11-16-x86_64/    ← 固定版 GE-Proton
├── prefix/                       ← 専用 Wine prefix
│   └── drive_c/Program Files/HoYoPlay/
│       └── games → ~/Games/PetitPlanet/games
├── games/                        ← PETIT_GAME_DIR（--game-dir で変更可）
└── logs/                         ← Proton ログ
```

外にできるのは全 umu ゲーム共用の `~/.local/share/umu/steamrt4`（約 300 MB、Steam Linux Runtime）のみです。

## トラブルシューティング

| 症状 | 原因 | 対処 |
|---|---|---|
| `Failed to unzip file` が出る | 公式インストーラの展開が Wine 上で失敗 | `petitplanet.sh install` を使う（`setup.sh` は最初からこれ） |
| HoYoPlay が崩れる／下に黒い帯が出る | タイル表示、または Wayland で 30 px 高い | 手順 3 の Hyprland ルールを入れ `scale` を合わせて再起動 |
| 「ゲーム開始」の数秒後に落ち、クラッシュログに `GetGfxDevicePtr() returns nullptr` と出る | `umu.exe` から起動すると保護モジュール（`mhypbase.dll`）が落ちる | `petitplanet.sh update` で起動スクリプトを更新（`UMU_USE_STEAM=1` を設定済み） |
| ムービー後に止まりワークスペース切替で直る | XWayland で動いている | `petitplanet.sh info` で `native` を確認（`PETIT_WAYLAND=0` 未指定）。Steam から起動した場合は意図的に XWayland になります（[Steam 入力](#steam-入力でコントローラーを使う)を参照） |
| ゲーム内で日本語・中国語が打てない | IME オフまたは fcitx5 未起動 | `petitplanet.sh info` の `IME=1` と fcitx5 起動を確認 |
| 候補ウィンドウが出ない／左上に固定 | Hyprland の仕様＋ゲーム側が座標を返さない | 下の[既知の制限](#既知の制限)を参照 |
| 別ドライブが選べない | Wine のダイアログが空フォルダ非対応 | 既定パスのままにし、`setup.sh --game-dir` でリンクする |
| `warning: …games is a real directory` | 以前 C ドライブに直接入れている | `…/HoYoPlay/games` の中身を `PETIT_GAME_DIR` へ移し空フォルダ削除後再起動 |
| 初回起動でしばらく無反応 | Steam Linux Runtime をダウンロード中 | 完了を待つ（端末か `logs/` を確認） |
| 固まって再起動できない | Wine プロセスが残っている | `petitplanet.sh kill` で終了 |

フリーズ調査には `tools/freeze-recorder.sh`（`socat`・`jq` が必要、Hyprland イベントと毎秒の GPU 使用率を `logs/freeze-*.log` に記録）または `petitplanet.sh trace` が使えます。

## 既知の制限

**入力メソッドの候補ウィンドウ**：fcitx5 での文字入力自体は可能ですが、フルスクリーンでは候補が出ず（Hyprland がフルスクリーン上に IME ポップアップを描かないため、[Hyprland #5399](https://github.com/hyprwm/Hyprland/issues/5399)）、ウィンドウモードでは左上に固定されます（`PROTON_LOG=+imm` でゲーム側が `ImmSetCompositionWindow` / `ImmSetCandidateWindow` を呼んでいないことを確認済み）。普段はフルスクリーンでスペース・数字キー変換し、必要なときだけ一時的にウィンドウ化するのが実用的です。

## 設計メモ

- **umu-launcher + バージョン固定の GE-Proton**：Steam なしで Steam Linux Runtime（pressure-vessel）を使え、Arch の更新や Steam の compatdata と干渉しません。バージョン固定＋チェックサム検証にしており、更新は `setup.sh --proton <tag>`（旧版も `runtime/` に残るため切り戻し容易）。
- **Linux 側から直接 7z 展開**：公式インストーラは Wine 上で `Failed to unzip file` で落ちますが、`.exe` 自体が 7z コンテナのため Linux 側で `C:\Program Files\HoYoPlay` に展開し `HYP_1_0_global\InstallPath` を登録しています。以降の更新は `HYUpdater` が通常通り行います。
- **シンボリックリンクで別ドライブ対応**：Wine のファイル選択ダイアログが空フォルダを選べないため、`C:\Program Files\HoYoPlay\games` を `PETIT_GAME_DIR` にリンクし `PRESSURE_VESSEL_FILESYSTEMS_RW` に追加しています。
- **既定でネイティブ Wayland**：NVIDIA + XWayland ではムービー後に画面が止まり GPU 使用率が 0% に張り付く（ワークスペース切替で 37% に復帰）現象が出たため `PROTON_ENABLE_WAYLAND=1` を既定にし、`WAYLANDDRV_IME=1` で fcitx5 を自動有効化しています。

| 項目 | ネイティブ Wayland（既定） | XWayland（`PETIT_WAYLAND=0`） |
|---|---|---|
| ムービー後のフリーズ | 発生しない | ほぼ毎回発生（ワークスペース切替で復帰） |
| ゲーム内の文字入力 | fcitx5 がそのまま動く（`WAYLANDDRV_IME=1`） | XIM の別途設定が必要（未確認） |
| HoYoPlay 下部の黒い帯 | あり（手順 3 のルールで解消） | なし |

## 確認済み環境とアンインストール

**実機確認環境**：Arch Linux（Omarchy）· Hyprland 0.57（Wayland）· RTX 3070（NVIDIA 620.73）· 2560×1440（1.25×）· GE-Proton11-16 · umu-launcher 1.4.4 · HoYoPlay 1.20.1.392 · fcitx5。

**アンインストール**（削除前にパスを確認）：

```bash
~/Games/PetitPlanet/petitplanet.sh kill
rm -rf ~/Games/PetitPlanet                  # 環境と既定のゲーム本体
# --game-dir で別ドライブを指定した場合はそちらも別途削除
rm -f ~/.local/share/applications/petitplanet.desktop \
      ~/.local/share/icons/hicolor/256x256/apps/petitplanet.png
# Hyprland：~/.config/hypr/petitplanet.lua と hyprland.lua の require 行も削除
```

`~/.local/share/umu` は他の umu ゲームと共有なので、不要な場合のみ削除してください。

## 免責事項とライセンス

miHoYo / HoYoverse / COGNOSPHERE とは無関係です。公式 Windows クライアントを動かすスクリプトのみを提供し、ゲームファイルの同梱・改変は一切行いません。非公式環境でのプレイに伴うアカウントリスクは自己責任でお願いします。本リポジトリのスクリプトとドキュメントは [MIT](LICENSE) ライセンスです。[umu-launcher](https://github.com/Open-Wine-Components/umu-launcher)（GPL-3.0）、[GE-Proton](https://github.com/GloriousEggroll/proton-ge-custom)、Steam Linux Runtime、HoYoPlay およびゲーム本体は各公式元から取得され、それぞれのライセンスに従います。

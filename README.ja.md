[简体中文](README.md) · [繁體中文](README.zh-TW.md) · [English](README.en.md) · **日本語**

# Linux で Proton を使って『星布谷地』（Petit Planet）を遊ぶ

> [!NOTE]
> - 本プロジェクトは **Linux** 専用です。Steam は任意です。コントローラーを使う場合は[Steam 入力でコントローラーを使う](#steam-入力でコントローラーを使う)をご覧ください。Windows では公式インストーラをそのままご利用ください。
> - miHoYo とは無関係であり、ゲームファイルは一切含まれていません。
> - 実機で確認したのは **Arch Linux（Omarchy）+ Hyprland（Wayland）+ NVIDIA RTX 3070** のみです。GNOME／KDE や AMD／Intel GPU は未確認で、`hypr/petitplanet.lua` も Hyprland 専用です。

**umu-launcher + GE-Proton** で HoYoPlay と『星布谷地』を動かします。単独でも Steam ライブラリからでも起動できます。

Proton、umu、Wine prefix を全部ひとつのフォルダ（既定 `~/Games/PetitPlanet`）に閉じ込めているので、Steam にも依存せず他のゲームとも混ざりません。umu と GE-Proton はバージョン固定＋チェックサム検証にしていて、ローリングアップデートで急に壊れるのを防いでいます。

ゲーム本体は別ドライブに逃がせますし、更新はそのまま HoYoPlay 任せで大丈夫です。NVIDIA + XWayland で踏んだムービー後のフリーズを避けるため既定でネイティブ Wayland（winewayland）を有効にしており、fcitx5 での文字入力も動いています（細かい結果や候補ウィンドウの制限は下を参照）。

## 構成はどうなるか

`setup.sh` を走らせた後のフォルダ構成です。

```
~/Games/PetitPlanet/              ← PETIT_HOME（setup.sh が作成）
├── petitplanet.sh                ← ランチャー（リポジトリからコピー）
├── petitplanet.env               ← パス設定（ゲーム場所、Proton バージョン）
├── installer/HoYoPlay_install.exe
├── runtime/
│   ├── umu/umu-run               ← umu-launcher zipapp（バージョン固定）
│   └── GE-Proton11-16-x86_64/    ← GE-Proton（バージョン固定）
├── prefix/                       ← このゲーム専用の Wine prefix
│   └── drive_c/Program Files/HoYoPlay/
│       └── games → /mnt/data/Games/PetitPlanet   ← 別ドライブへのリンク
└── logs/                         ← Proton のログ

/mnt/data/Games/PetitPlanet/      ← PETIT_GAME_DIR（ゲーム本体、数十 GB）
```

外にできるのは umu が落とす Steam Linux Runtime コンテナ（`~/.local/share/umu/steamrt4`、約 300 MB）だけで、他の umu ゲームと共有されます。

リポジトリに入っているのは `setup.sh`（環境構築）、`petitplanet.sh`（普段のランチャー）、`hypr/petitplanet.lua`（Hyprland ルール）、`applications/petitplanet.desktop`（メニュー用テンプレート）、`tools/freeze-recorder.sh`（フリーズ調査用の記録スクリプト）の 5 つです。

## 事前に必要なもの

Vulkan ドライバが入った x86_64 Linux 環境。空き容量は環境用に 1.5 GB ほど、ゲーム本体用に 50 GB 以上は見ておいた方が安心です。

必要なパッケージは `curl`、`tar`、`7z`（`7zip` か `p7zip`）、`python3`。メニューアイコンも作るなら `imagemagick` も入れます。Arch / Omarchy：

```bash
sudo pacman -S --needed curl tar 7zip python imagemagick
```

公式サイトから Windows 版インストーラ（`PetitPlanet_install_ua_xxxxxxxx.exe` のような名前）も先に落としておきます。

ゲーム内で日本語・中国語を打つなら `text-input-v3` 対応の Wayland コンポジタと入力メソッドが必要です。自分は **fcitx5** を使っています。

## 入れ方

### ステップ 1：リポジトリと公式インストーラを用意する

リポジトリを clone して、落としたインストーラを `~/Downloads` あたりに置いておきます。

```bash
git clone https://github.com/TW527E/petitplanet-linux-proton.git ~/Projects/petitplanet-linux-proton
cd ~/Projects/petitplanet-linux-proton
```

### ステップ 2：setup.sh を実行する

インストーラのパスを渡して `setup.sh` を実行します。ゲーム本体を別ドライブに逃がすなら `--game-dir` を付けます。

```bash
./setup.sh --installer ~/Downloads/PetitPlanet_install_ua_xxxxxxxx.exe \
           --game-dir /mnt/data/Games/PetitPlanet
```

別ドライブにしないなら `--game-dir` は不要（既定 `<home>/games`）。他は `--home`（既定 `~/Games/PetitPlanet`）、`--proton`（既定 `GE-Proton11-16`）、`--no-desktop`（メニュー項目を作らない）、`--no-install`（ランタイムだけ用意して HoYoPlay は入れない）。

実行すると umu-launcher と GE-Proton の取得・検証、`petitplanet.sh` のコピーと `petitplanet.env` の生成、prefix 作成と Linux 側からのインストーラ展開、`games` リンク作成、メニュー項目とアイコンの作成まで自動で走ります。

初回は umu が約 300 MB の Steam Linux Runtime を落とすので、数分止まったように見えても正常です。

### ステップ 3：Hyprland のウィンドウルールを追加する（Hyprland ユーザー向け）

ルールをコピーしてリロードします。

```bash
cp hypr/petitplanet.lua ~/.config/hypr/petitplanet.lua
echo 'require("hypr.petitplanet")' >> ~/.config/hypr/hyprland.lua
hyprctl reload && hyprctl configerrors
```

HoYoPlay は固定サイズの CEF ウィンドウなので、タイル表示されると上半分だけ描かれて下が真っ黒になります。フローティング＋中央表示にしておく必要があり、さらにネイティブ Wayland で下に出る 30 px の黒い帯も、メインウィンドウを内容サイズに固定して消しています。

**リロード前に `petitplanet.lua` 冒頭の `scale` を変更してください**（`hyprctl monitors` の `scale` に合わせる）。HoYoPlay の内容は常に 1280×720 物理ピクセルなので、`scale` で割って論理サイズを出しています（自分の 1.25 倍環境では 1024×576、等倍なら `1`）。

Hyprland の Lua 設定形式（Omarchy 現行形式）で書いています。旧来の `hyprland.conf` ならおおよそ `windowrule = float, center, class:^(hyp\.exe|steam_app_[0-9]+)$, title:^(Dialog - )?HoYoPlay$` と `windowrule = size 1024 576, class:^(hyp\.exe|steam_app_[0-9]+)$, title:^(HoYoPlay)$` に相当します（バージョンで構文が違うので Hyprland wiki も確認してください）。

### ステップ 4：HoYoPlay を起動してゲームをダウンロードする

アプリメニューから「星布谷地」を開くか、端末で実行します。

```bash
~/Games/PetitPlanet/petitplanet.sh
```

**ゲームを入手（Get Game）** をクリックして、利用規約は自分で確認して同意します。

**インストール先は変えないでください**（既定の `C:\Program Files\HoYoPlay\games\Petit Planet Game` のまま）。すでに `--game-dir` へリンクされているので空き容量も別ドライブ基準になります。そのまま **インストール開始（Start Installation）** を押して完了を待ちます。

Wine のファイル選択ダイアログで別ドライブを選ぼうとしても、ファイル選択用ダイアログなので空フォルダが選べません。リンクを迂回すると逆に C ドライブに入ってしまいます。

### ステップ 5：遊ぶ

ダウンロードが終わったら **ゲーム開始（Start Game）** を押すだけです。

ログにアンチチートのカーネルドライバ失敗（`initDriver Failed` など）が出ますが、Wine は Windows のカーネルドライバを読み込めません。原神と同じで、プレイには支障ありません。

## Steam 入力でコントローラーを使う

Steam 入力（Steam Input）でキーボードとマウスの操作をコントローラーに割り当てられます。Steam から起動しても GE-Proton、prefix、ゲームファイルは共通で、更新は引き続き HoYoPlay が行います。

旧版をお使いの場合は、更新したリポジトリの直下で `install -m 0755 petitplanet.sh ~/Games/PetitPlanet/petitplanet.sh` を実行してください。`--home` を指定した場合はコピー先を読み替えてください。Hyprland ではステップ 3 のウィンドウルールも更新し、`scale` はご自分の設定を引き継いでください。

1. タスクトレイの HoYoPlay も含めて完全に終了し、コントローラーを接続します。Steam の「ゲーム」から「非 Steam ゲームをマイライブラリに追加」を選びます。
2. インストール先の `~/Games/PetitPlanet/petitplanet.sh` を選び、ショートカット名を `Petit Planet` にします。起動オプションは空欄のまま、Steam オーバーレイは有効にします。スクリプトが Proton を起動するので、Windows の `.exe` を指定したり、Steam Play の互換ツールを強制したりしないでください。
3. 「プロパティ → コントローラー」で Steam 入力を有効にし、「コントローラーレイアウト → コミュニティレイアウト」からキーボードとマウス用のレイアウトを適用します。見つからない場合はショートカット名を `星布谷地` に変えてみるか、「キーボード（WASD）とマウス」テンプレートを使ってください。
4. Steam で「プレイ」、HoYoPlay で「ゲーム開始」を押します。ゲームを終了しても Steam に「実行中」と表示される場合は、タスクトレイから HoYoPlay も終了してください。

デスクトップレイアウトのまま切り替わらない場合は、Steam の起動オプションに `PETIT_WAYLAND=0 %command%` を入力し、XWayland で起動し直してください。NVIDIA 環境ではムービー後のフリーズが再発することがあります。起動オプションを空欄にすると既定の設定に戻ります。

## 普段の使い方

普段はアプリメニューから開くだけです。端末から使うサブコマンドもいくつか入れてあります。

```bash
P=~/Games/PetitPlanet/petitplanet.sh
$P                 # HoYoPlay を起動
$P info            # パス、バージョン、Wayland モードを表示
$P kill            # この prefix のプロセスを全部落とす（固まったとき用）
$P run some.exe    # 同じ prefix で別の exe を実行
$P tricks vcrun2022  # この prefix に winetricks コンポーネントを入れる
$P install         # HoYoPlay を再インストール／修復（ゲーム本体は残る）
$P trace           # Wine のフォーカス・ウィンドウイベントログ付きで起動
```

一時的に切り替えたいときは環境変数で上書きできます。`PETIT_WAYLAND=0` で XWayland に戻し、`WAYLANDDRV_IME=0` で Wayland の IME 連携をオフ、`PETIT_GAME_DIR` や `PETIT_PROTON` で `petitplanet.env` を上書きします。

デバッグ時は `UMU_LOG=debug` か `PROTON_LOG=1` を付けると `~/Games/PetitPlanet/logs/` にログが出ます。

## なぜこういう作りにしているか

### なぜ umu-launcher とバージョン固定の GE-Proton なのか

[umu-launcher](https://github.com/Open-Wine-Components/umu-launcher) なら Steam を立ち上げずに Steam Linux Runtime コンテナ（pressure-vessel）の中で Proton を動かせます。スクリプトを Steam ライブラリに追加しても Proton のバージョンは自分で管理でき、prefix は Steam の compatdata と別に保管されます。

GE-Proton を選んだのはゲーム向け修正とコーデックが入っていて `umu-run winetricks` もこれを前提にしているため。バージョン固定は動いていた環境が急に壊れるのを避けるためで、上げたいときは `setup.sh --proton 新バージョン` を走らせます。古い版も `runtime/` に残るので、何かあれば `petitplanet.env` の `PETIT_PROTON` を戻すだけです。

### なぜ公式インストーラをそのまま動かさないのか

最初に公式インストーラをそのまま Wine で動かしたら、「Failed to unzip file. Please try again.」で止まりました。

中身を追うと、同梱の `app.7z` と `7z.exe` を `%TEMP%` に出して 7z を呼んでいるだけでした。同じ prefix でその `7z.exe` を手動実行して展開すると普通に通り、アーカイブも壊れていません。コケていたのはインストーラ外側の処理でした。

`.exe` 自体が 7z コンテナなので（`7z l PetitPlanet_install_*.exe` で一覧できる）、`petitplanet.sh install` で Linux 側から直接 `C:\Program Files\HoYoPlay` に展開し、バージョンフォルダの `launcher.exe` をルートにコピーして、HoYoPlay が自分の位置を引くためのレジストリ `HKLM\...\Uninstall\HYP_1_0_global\InstallPath` を書いています。仕上がりは公式インストールと同じで、以降の更新も `HYUpdater` が普通にやってくれます。

### なぜシンボリックリンクで別ドライブに置くのか

SSD の空きが足りず、ext4 の 2 TB HDD（`/mnt/data`）に入れたくて最初は Wine で `G:` ドライブを割り当てました。ただ **カスタムインストール先（Custom installation path）** を押すと開く Wine のダイアログがファイル選択用で、空のフォルダをどうしても選べませんでした。

それなら既定の `games` フォルダごとシンボリックリンクにしてしまえばいい、ということでこうしています。

```
C:\Program Files\HoYoPlay\games → /mnt/data/Games/PetitPlanet
```

Wine がリンク先を辿るので、HoYoPlay 側でもちゃんと空き容量 1.39 TB として認識されます。`petitplanet.sh` で `PRESSURE_VESSEL_FILESYSTEMS_RW` にも追加し、起動のたびにリンクが切れていないか確認しています。

ゲーム用ドライブは Linux ネイティブのファイルシステム（ext4、btrfs、xfs）にしてください。NTFS／exFAT は大文字小文字や権限で Proton がよく転けます。HDD でも普通に遊べますが、ロードは SSD より遅いです。ここは容量とのトレードオフで妥協しています。

### なぜ既定でネイティブ Wayland にしているのか

Proton 既定の XWayland ではゲーム自体は普通に動くのに、ムービーが終わるたびに画面が完全に止まり、別ワークスペースへ切り替えて戻らないと動き出しませんでした。

`tools/freeze-recorder.sh` を裏で回しつつ `petitplanet.sh trace` で調べたところ、止まっていた 15 秒間はプロセスも落ちずフォーカスも失っていないのに **GPU 使用率だけ 0%** で最後のフレームに張り付いていました。ワークスペースを切り替えて戻った瞬間（ウィンドウが非表示→再表示された瞬間）、GPU 使用率が一気に 37% まで戻りました。

詰まっていたのは自分の NVIDIA ドライバ + XWayland 経由で DXVK の swapchain を出す部分です。ネイティブ Wayland（`PROTON_ENABLE_WAYLAND=1`）で直接 Hyprland へ画面を渡すようにしたら、30 秒に何度も止まっていたのが嘘みたいに一度も止まらなくなり、ムービー後もそのまま抜けるようになりました。

Proton が XWayland 既定なのは `winewayland` がまだ新しく、IME が手動有効だったり一部ランチャーの挙動がズレたりするためです。ただこのゲームは自分の環境だと XWayland の地雷を直撃するので、ここでは Wayland を既定にしています。合わなければ `PETIT_WAYLAND=0` で戻せます。

自分の環境での比較：

| 項目 | ネイティブ Wayland（既定） | XWayland（`PETIT_WAYLAND=0`） |
|---|---|---|
| ムービー後の画面フリーズ | 起きなくなった | ほぼ毎回起きる（ワークスペース切替で復帰） |
| ゲーム内の日本語・中国語入力 | fcitx5 がそのまま動く（`WAYLANDDRV_IME=1`） | XIM の設定が別途必要（未テスト） |
| 入力メソッドの候補ウィンドウ | フルスクリーンで非表示、ウィンドウでは左上固定 | 未テスト |
| HoYoPlay 下部の黒い帯 | あり（ステップ 3 のルールで解消） | なし |
| 右下お知らせポップアップの黒枠 | 未確認 | あり |

ネイティブ Wayland の副作用は二つとも潰してあります。`winewayland` は `zwp_text_input_v3` が既定オフなのでランチャー側で `WAYLANDDRV_IME=1` を立てており、HoYoPlay 下部の 30 px の黒い帯はステップ 3 のサイズルールで抑えています。

## 踏んだ落とし穴

| 症状 | 原因 | 対処 |
|---|---|---|
| インストーラで「Failed to unzip file」 | 公式インストーラの展開処理が Wine 上で失敗 | `petitplanet.sh install` を使う（`setup.sh` は最初からこれ） |
| HoYoPlay の上半分だけ描画され下が真っ黒 | ウィンドウがタイル表示されている | [ステップ 3](#ステップ-3hyprland-のウィンドウルールを追加するhyprland-ユーザー向け)のフローティングルールを入れて再起動（新規ウィンドウから有効） |
| HoYoPlay の下に黒い帯が出る | ネイティブ Wayland でウィンドウが内容より 30 px 高い | [ステップ 3](#ステップ-3hyprland-のウィンドウルールを追加するhyprland-ユーザー向け)のルールを入れ、`scale` をモニター倍率に合わせる |
| ムービー後に止まり、ワークスペース切替で直る | XWayland で動いている | `petitplanet.sh info` で `native` か確認。XWayland なら `PETIT_WAYLAND=0` や Wayland 外起動を確認 |
| 候補ウィンドウが出ない／左上に張り付く | Hyprland がフルスクリーン上に IME ポップアップを描かない＋ゲームが入力欄座標を返さない | 直せない。[こっちでは直せない既知の問題](#こっちでは直せない既知の問題)を参照 |
| ゲーム内で中国語・日本語が打てない | IME 連携オフ、または fcitx5 未起動 | `petitplanet.sh info` の `IME=1` と fcitx5 の起動を確認。XWayland なら XIM が必要 |
| 右下お知らせポップアップに黒枠 | XWayland の Wine がピクセル単位の透過に非対応 | 見た目だけなので右上の ✕ で閉じる |
| インストール先に別ドライブを選べない | Wine のファイルダイアログが空フォルダを選べない | 選ばず既定パスのまま。[なぜシンボリックリンクで別ドライブに置くのか](#なぜシンボリックリンクで別ドライブに置くのか)を参照 |
| 起動時に `warning: …games is a real directory` | 以前 C ドライブに既定パスで入れている | `…/HoYoPlay/games` の中身を `PETIT_GAME_DIR` に移し、空の `games` を消して再起動すればリンクが張られる |
| 初回起動でしばらく無反応 | umu が Steam Linux Runtime をダウンロード中 | 終わるまで待つ。`logs/` か端末出力を見る |
| 固まって再起動できない | Wine プロセスが残っている | `petitplanet.sh kill` で全部落とす |

フリーズを自分で調べるならリポジトリの記録スクリプトが使えます。

```bash
tools/freeze-recorder.sh          # 回したまま再現し、Ctrl+C で止める
```

`socat` と `jq` が必要で、Hyprland イベントと毎秒のウィンドウ状態・CPU・NVIDIA GPU 使用率（`nvidia-smi`）を `~/Games/PetitPlanet/logs/freeze-*.log` に書きます。Wine 側のフォーカスイベントは `petitplanet.sh trace` で見られます。

## こっちでは直せない既知の問題

外から直せない面倒な点がひとつあって、**入力メソッドの候補ウィンドウ**です。文字入力自体はできるのに、フルスクリーンでは候補が出ず、ウィンドウモードではゲームウィンドウの左上に固定されます。

フルスクリーンで出ないのは Hyprland 側の問題で、ネイティブ Wayland の fcitx5 ポップアップをフルスクリーンウィンドウの上に描いてくれません（[Hyprland #5399](https://github.com/hyprwm/Hyprland/issues/5399)）。「Hyprland からは最大化扱い、ゲーム側からはフルスクリーン扱い」も試して候補自体は出たのですが、ゲーム画面の一部が切れて遊ぶどころではなくなり諦めました。

ウィンドウモードで左上に固定されるのはゲーム側です。`PROTON_LOG=+imm` で入力を録ったら変換更新が 26 回走っているのに、`ImmSetCompositionWindow` も `ImmSetCandidateWindow` も一度も呼ばれていませんでした。Wine が座標をもらえないので `(0, 0)` に出るしかありません。

今はフルスクリーンのままスペースキーと数字キーで変換し、どうしても候補を見たいときだけ一時的にウィンドウモードにしています。

## 自分の環境で試した結果

環境：**Arch Linux（Omarchy）+ Hyprland 0.57（Wayland）+ RTX 3070（NVIDIA 620.73）+ 2560×1440（倍率 1.25）+ GE-Proton11-16 + umu-launcher 1.4.4 + HoYoPlay 1.20.1.392 + fcitx5**。

Linux 側からの HoYoPlay 展開・インストール、ランチャー画面・お知らせ・通信、別ドライブへのダウンロード、起動・ログイン・プレイ、ネイティブ Wayland でのムービー後フリーズ解消、ゲーム内 fcitx5 中国語入力、Hyprland ルールでの HoYoPlay 黒帯解消は全部実機で確認済みです。

残っている不満は上の候補ウィンドウだけです。

## 消したいとき

プロセスを落としてからフォルダを消します（ゲーム側のパスはよく確認してから実行）。

```bash
~/Games/PetitPlanet/petitplanet.sh kill
rm -rf ~/Games/PetitPlanet                 # 環境フォルダ
rm -rf /mnt/data/Games/PetitPlanet         # ゲーム本体（パスを要確認！）
rm -f ~/.local/share/applications/petitplanet.desktop \
      ~/.local/share/icons/hicolor/256x256/apps/petitplanet.png
# Hyprland：~/.config/hypr/petitplanet.lua と hyprland.lua の require 行も削除
```

`~/.local/share/umu` は他の umu ゲームと共有なので、他に umu ゲームがないときだけ消してください。

## 免責事項

miHoYo / HoYoverse / COGNOSPHERE とは無関係です。公式 Windows クライアントを Linux で動かすためのスクリプトだけで、ゲームファイルの同梱や改変はしていません。非公式環境でのプレイに伴うアカウントリスクは自己責任でお願いします。

## ライセンス

このリポジトリのスクリプトとドキュメントは [MIT](LICENSE) ライセンスで、第三者のコードは含んでいません。

以下はリポジトリに含まれず、`setup.sh` が公式から取得するか自分で用意するもので、それぞれ元のライセンスに従います。

- [umu-launcher](https://github.com/Open-Wine-Components/umu-launcher)（GPL-3.0）
- [GE-Proton](https://github.com/GloriousEggroll/proton-ge-custom)（各コンポーネントのライセンスに従う）
- Steam Linux Runtime（umu がダウンロード）
- HoYoPlay と『星布谷地』ゲーム本体（miHoYo のプロプライエタリソフトウェア）

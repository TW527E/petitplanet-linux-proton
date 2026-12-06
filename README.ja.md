[简体中文](README.md) · [繁體中文](README.zh-TW.md) · [English](README.en.md) · **日本語**

# Linux で Proton を使って『星布谷地』（Petit Planet）を遊ぶ

> [!NOTE]
> これは **Linux** 専用です。Steam は不要で、既存の Steam 環境にも手を出しません。Windows なら普通に公式インストーラを使ってください。
> このプロジェクトは miHoYo とは一切関係がなく、ゲームのファイルも含まれていません。
> 自分が実機で確認したのは **Arch Linux（Omarchy）+ Hyprland（Wayland）+ NVIDIA RTX 3070** だけです。GNOME や KDE など他のデスクトップ環境や、AMD／Intel GPU では試していません。また `hypr/petitplanet.lua` は Hyprland 専用です。

**umu-launcher + GE-Proton** を使って、Steam を介さずに miHoYo の HoYoPlay ランチャーと『星布谷地』を Linux 上で動かすためのスクリプトです。

Proton・umu・Wine prefix は全部ひとつのフォルダ（既定は `~/Games/PetitPlanet`）にまとめるので、Steam にも依存せず、他のゲームと prefix が混ざることもありません。umu と GE-Proton はバージョンを固定してチェックサムも検証しているので、システムや Steam の更新で急に動かなくなる心配も減らせます。

システムドライブの空きが少ない場合はゲーム本体だけ別ドライブに置けますし、ランチャーやゲームの更新もそのまま HoYoPlay 任せで動きます。さらに既定でネイティブ Wayland（winewayland）を使うようにして、NVIDIA + XWayland 環境で踏んだ「ムービー後に画面が固まる」問題を回避しています。ゲーム内の fcitx5 入力も確認済みです（詳しくは[自分の環境で試した結果](#自分の環境で試した結果)と[こっちでは直せない既知の問題](#こっちでは直せない既知の問題)を見てください）。

## 構成はどうなるか

`setup.sh` を実行すると、フォルダ構成はだいたいこうなります。

```
~/Games/PetitPlanet/              ← PETIT_HOME（setup.sh が作成）
├── petitplanet.sh                ← ランチャー（このリポジトリからコピー）
├── petitplanet.env               ← パス設定（ゲームの場所、Proton のバージョン）
├── installer/HoYoPlay_install.exe
├── runtime/
│   ├── umu/umu-run               ← umu-launcher zipapp（バージョン固定）
│   └── GE-Proton11-16-x86_64/    ← GE-Proton（バージョン固定）
├── prefix/                       ← このゲーム専用の Wine prefix
│   └── drive_c/Program Files/HoYoPlay/
│       └── games → /mnt/data/Games/PetitPlanet   ← 別ドライブへのシンボリックリンク
└── logs/                         ← Proton のログ

/mnt/data/Games/PetitPlanet/      ← PETIT_GAME_DIR（ゲーム本体、数十 GB）
```

このフォルダの外に置かれるのは umu が自動で落としてくる Steam Linux Runtime コンテナ（`~/.local/share/umu/steamrt4`、約 300 MB）だけで、これは他の umu ゲームと共有されます。

リポジトリの中身はシンプルで、`setup.sh` が環境を一括で作るスクリプト、`petitplanet.sh` が普段起動するランチャー、`hypr/petitplanet.lua` が Hyprland のウィンドウルール、`applications/petitplanet.desktop` がアプリメニュー用のテンプレート、`tools/freeze-recorder.sh` がフリーズ原因を調べたときの記録スクリプトです。

## 事前に必要なもの

Vulkan ドライバが入った x86_64 の Linux 環境が必要です。空き容量は環境用に 1.5 GB ほど、ゲーム本体用に別途 50 GB 以上は見ておいた方がいいです。

パッケージは `curl`、`tar`、`7z`（`7zip` か `p7zip`）、`python3` が必要で、メニューアイコンも作りたいなら `imagemagick` も入れます。Arch / Omarchy ならこれ一行で揃います。

```bash
sudo pacman -S --needed curl tar 7zip python imagemagick
```

あとは公式サイトから Windows 版インストーラ（`PetitPlanet_install_ua_xxxxxxxx.exe` のようなファイル）を先にダウンロードしておきます。

ゲーム内で日本語・中国語を打つ場合は、`text-input-v3` 対応の Wayland コンポジタと入力メソッドが必要です。自分は **fcitx5** で確認しました。

## 入れ方

### ステップ 1：リポジトリと公式インストーラを用意する

リポジトリを clone して、公式サイトから落とした Windows 版インストーラを `~/Downloads` あたりに置いておきます。

```bash
git clone https://github.com/TW527E/petitplanet-linux-proton.git ~/Projects/petitplanet-linux-proton
cd ~/Projects/petitplanet-linux-proton
```

### ステップ 2：setup.sh を実行する

ダウンロードしたインストーラのパスを渡して `setup.sh` を実行します。ゲーム本体を別ドライブに置きたいときは `--game-dir` も付けます。

```bash
./setup.sh --installer ~/Downloads/PetitPlanet_install_ua_xxxxxxxx.exe \
           --game-dir /mnt/data/Games/PetitPlanet
```

別ドライブに置かないなら `--game-dir` は省略して大丈夫です（既定は `<home>/games`）。他には `--home`（環境フォルダの変更、既定 `~/Games/PetitPlanet`）、`--proton`（別の GE-Proton バージョンを指定、既定 `GE-Proton11-16`）、`--no-desktop`（アプリメニュー項目を作らない）、`--no-install`（ランタイムだけ用意して HoYoPlay は入れない）が使えます。

実行すると umu-launcher と GE-Proton のダウンロードとチェックサム検証、ランチャーのコピーと `petitplanet.env` の書き出し、prefix の作成と Linux 側からのインストーラ展開、`games` リンクの作成、アプリメニューとアイコンの作成まで一気に終わります。

初回だけは umu が Steam Linux Runtime（約 300 MB）をダウンロードするので、数分止まったように見えてもそのまま待ってください。

### ステップ 3：Hyprland のウィンドウルールを追加する（Hyprland ユーザー向け）

Hyprland を使っているなら、ルールを入れて設定を再読み込みします。

```bash
cp hypr/petitplanet.lua ~/.config/hypr/petitplanet.lua
echo 'require("hypr.petitplanet")' >> ~/.config/hypr/hyprland.lua
hyprctl reload && hyprctl configerrors
```

これで二つの問題を直します。ひとつ目は HoYoPlay をフローティング＋中央表示にすること（固定サイズの CEF ウィンドウなので、タイル表示されると上半分しか描かれず下が真っ黒になります）。ふたつ目はメインウィンドウを内容のサイズに固定して、ネイティブ Wayland で下に出る 30 px の黒い帯を消すことです。

**先に `petitplanet.lua` 冒頭の `scale` を自分のモニター倍率に合わせてください**（`hyprctl monitors` の `scale`）。HoYoPlay の内容は常に 1280×720 物理ピクセルなので、`scale` で割った論理サイズに換算しています。等倍なら `1` にします。

ちなみにこのルールは Hyprland の Lua 設定形式（現在の Omarchy の形式）です。旧来の `hyprland.conf` を使っている場合は、だいたい `windowrule = float, center, class:^(hyp\.exe)$` と `windowrule = size 1024 576, class:^(hyp\.exe)$, title:^(HoYoPlay)$` に相当します（バージョンで構文が違うので Hyprland wiki も確認してください）。

### ステップ 4：HoYoPlay を起動してゲームをダウンロードする

端末からランチャーを実行するか、アプリメニューから「星布谷地」を開きます。

```bash
~/Games/PetitPlanet/petitplanet.sh
```

開いたら **ゲームを入手（Get Game）** をクリックして、利用規約は自分で読んで同意します。

**インストール先は変えないでください。** 既定の `C:\Program Files\HoYoPlay\games\Petit Planet Game` のままで大丈夫です。ここがすでに `--game-dir` へのリンクになっていて、空き容量もそちらのドライブが表示されます。あとは **インストール開始（Start Installation）** を押してダウンロードが終わるのを待つだけです。

Wine のファイル選択ダイアログから別ドライブを選ぼうとしても、あのダイアログは「ファイル」を選ぶ仕様なので空フォルダは選べません。リンクを迂回すると逆に C ドライブに入ってしまいます。

### ステップ 5：遊ぶ

ダウンロードが終わったら、HoYoPlay の **ゲーム開始（Start Game）** を押せば起動します。

起動ログにアンチチートのカーネルドライバ関連のエラー（`initDriver Failed` など）が出ますが、Wine は Windows のカーネルドライバを読み込めないので想定どおりです。原神と同じで、プレイ自体には影響しません。

## 普段の使い方

普段はアプリメニューから開くか、`petitplanet.sh` をそのまま実行します。いくつかサブコマンドも用意しています。

```bash
P=~/Games/PetitPlanet/petitplanet.sh
$P                 # HoYoPlay を起動
$P info            # パス、バージョン、Wayland モードを確認
$P kill            # この prefix のプロセスを全部終了（固まったときに便利）
$P run some.exe    # 同じ prefix で別の exe を実行
$P tricks vcrun2022  # この prefix に winetricks のコンポーネントを入れる
$P install         # HoYoPlay の再インストール／修復（ダウンロード済みゲームは残る）
$P trace           # Wine のフォーカス・ウィンドウイベントをログ出力しながら起動
```

一時的に設定を変えたいときは環境変数を使います。`PETIT_WAYLAND=0` で XWayland に戻せますし、`WAYLANDDRV_IME=0` で Wayland の IME 連携を切れます。`PETIT_GAME_DIR` や `PETIT_PROTON` も `petitplanet.env` の値を上書きできます。

デバッグしたいときは `UMU_LOG=debug` や `PROTON_LOG=1` を付けて起動すると、`~/Games/PetitPlanet/logs/` にログが出ます。

## なぜこういう作りにしているか

### なぜ umu-launcher とバージョン固定の GE-Proton なのか

[umu-launcher](https://github.com/Open-Wine-Components/umu-launcher) は Proton を Steam Linux Runtime コンテナ（pressure-vessel）の中で動かしてくれるので、Steam を起動しなくても Steam とほぼ同じ環境になり、prefix と Proton のバージョンも自分で管理できます。ローリングアップデートでコロコロ変わるシステム Wine より安定しますし、Steam に非 Steam ゲームとして登録して compatdata が散らかることもありません。

GE-Proton にはゲーム向けの修正やメディアコーデックが入っていて、umu 側もこれを前提にしています（`umu-run winetricks` には GE-Proton か UMU-Proton が必要）。バージョンを固定しているのは、動いている組み合わせを勝手に壊さないためです。上げたいときは `setup.sh --proton 新バージョン` を走らせればよく、古い版も `runtime/` に残るので `petitplanet.env` の `PETIT_PROTON` を戻せばすぐ切り戻せます。

### なぜ公式インストーラをそのまま動かさないのか

最初は普通に公式インストーラを Wine で動かしてみたんですが、「Failed to unzip file. Please try again.」と出て失敗しました。

調べてみると、インストーラは同梱の `app.7z` と `7z.exe` を `%TEMP%` に取り出して 7z を呼んでいました。ところが同じ prefix 内でその `7z.exe` を手動実行して同じファイルを展開すると普通に成功するし、アーカイブも壊れていません。つまり失敗しているのはインストーラ外側の処理だけでした。

インストーラの `.exe` 自体が 7z コンテナなので（`7z l PetitPlanet_install_*.exe` で中身が見える）、Linux 側で直接 `C:\Program Files\HoYoPlay` に展開し、バージョンフォルダの `launcher.exe` をルートにコピーして、HoYoPlay が自分の場所を探すためのレジストリ `HKLM\...\Uninstall\HYP_1_0_global\InstallPath` を書き込む形にしました。

これで公式インストールと中身は完全に同じになり、その後の更新も `HYUpdater` が普通にやってくれます。

### なぜシンボリックリンクで別ドライブに置くのか

ゲームを `/mnt/data` に置きたくて、最初は Wine で `G:` ドライブを割り当てました。ただ HoYoPlay で **カスタムインストール先（Custom installation path）** を選ぶと開く Wine のダイアログがファイル選択用で、空のフォルダが選べませんでした。

そこで HoYoPlay の既定の `games` フォルダ自体をシンボリックリンクにしています。

```
C:\Program Files\HoYoPlay\games → /mnt/data/Games/PetitPlanet
```

Wine はリンク先をそのまま辿るので、空き容量チェックもちゃんと別ドライブの容量になります。`petitplanet.sh` で `PRESSURE_VESSEL_FILESYSTEMS_RW` にこのディレクトリを追加してコンテナからの読み書きを保証し、起動のたびにリンクが消えていないかも確認しています。

なお、ゲームを置くドライブは Linux ネイティブのファイルシステム（ext4、btrfs、xfs など）にしてください。NTFS や exFAT は大文字小文字や権限まわりで Proton のゲームがこけやすいです。自分は ext4 の HDD に入れていますが普通に遊べます（ロードは SSD より遅いです）。

### なぜ既定でネイティブ Wayland にしているのか

Proton 既定の XWayland で動かしていたとき、ゲーム自体は普通に動くのにムービーが終わるたびに画面が止まり、別のワークスペースに切り替えて戻らないと復活しない現象が毎回起きていました。

`tools/freeze-recorder.sh` と `petitplanet.sh trace` で記録を取ってみると、固まっている間もプロセスは落ちておらずフォーカスも奪われていないのに、**GPU 使用率だけ 0% に落ちて**最後のフレームで止まっていました。ワークスペースを切り替えるとウィンドウが一度隠れて再表示され、XWayland の描画経路が作り直されて GPU がすぐ復帰する、という流れでした。

要は NVIDIA ドライバ + XWayland 経由で DXVK の swapchain を出す部分が詰まっていました。ネイティブ Wayland（`PROTON_ENABLE_WAYLAND=1`）にして XWayland を通さず直接 Hyprland へ画面を渡すようにしたら、ムービー後のフリーズは一度も起きなくなりました。

Proton が XWayland を既定にしているのは、`winewayland` がまだ新しくて IME などを手動で有効にする必要があったり、一部ランチャーの挙動が微妙だったりするからです。ただこのゲームは自分の環境だと XWayland の地雷を踏むので、ここでは逆に Wayland を既定にしています。もし別の環境で合わなければ `PETIT_WAYLAND=0` で戻せます。

自分の環境での二つのモードの違いはこんな感じです。

| 項目 | ネイティブ Wayland（既定） | XWayland（`PETIT_WAYLAND=0`） |
|---|---|---|
| ムービー後の画面フリーズ | 起きなくなった | ほぼ毎回起きる（ワークスペース切替で復帰） |
| ゲーム内の日本語・中国語入力 | fcitx5 がそのまま動く（`WAYLANDDRV_IME=1`） | XIM の設定が別途必要（未テスト） |
| 入力メソッドの候補ウィンドウ | フルスクリーンでは非表示、ウィンドウでは左上固定 | 未テスト |
| HoYoPlay 下部の黒い帯 | あり（ステップ 3 のルールで解消） | なし |
| 右下お知らせポップアップの黒枠 | 未確認 | あり |

ネイティブ Wayland の副作用は二つとも対処済みです。`winewayland` は IME 連携（`zwp_text_input_v3`）が既定でオフなのでランチャー側で `WAYLANDDRV_IME=1` を入れており、HoYoPlay 下部の 30 px の黒い帯はステップ 3 のサイズルールで消しています。

## 踏んだ落とし穴

| 症状 | 原因 | 対処 |
|---|---|---|
| インストーラで「Failed to unzip file」が出る | 公式インストーラの展開処理が Wine で失敗する | `petitplanet.sh install` を使う（`setup.sh` は最初からこれ） |
| HoYoPlay の上半分しか表示されず下が真っ黒 | ウィンドウがタイル表示されている | [ステップ 3](#ステップ-3hyprland-のウィンドウルールを追加するhyprland-ユーザー向け)のフローティングルールを入れて HoYoPlay を再起動する（新規ウィンドウから有効） |
| HoYoPlay の下に黒い帯が出る | ネイティブ Wayland でウィンドウが内容より 30 px 高い | [ステップ 3](#ステップ-3hyprland-のウィンドウルールを追加するhyprland-ユーザー向け)のルールを入れ、`scale` がモニター倍率と合っているか確認する |
| ムービー後に画面が止まり、ワークスペース切替で直る | XWayland で動いている | `petitplanet.sh info` で `native` と出ているか確認。XWayland なら `PETIT_WAYLAND=0` や Wayland セッション外起動になっていないか確認 |
| 候補ウィンドウが出ない／左上に固定される | Hyprland がフルスクリーン上に IME ポップアップを描かない＋ゲームが入力欄位置を返さない | 直せない。[こっちでは直せない既知の問題](#こっちでは直せない既知の問題)を参照 |
| ゲーム内で中国語・日本語が打てない | IME 連携が無効、または fcitx5 が動いていない | `petitplanet.sh info` で `IME=1` になっているかと fcitx5 の起動を確認。XWayland なら XIM が必要 |
| 右下のお知らせポップアップに黒い枠が出る | XWayland モードでは Wine がピクセル単位の透過に非対応 | 見た目だけなので右上の ✕ で閉じる |
| インストール先に別ドライブを選べない | Wine のファイルダイアログが空フォルダを選べない | 選ばず既定パスのままにする。[なぜシンボリックリンクで別ドライブに置くのか](#なぜシンボリックリンクで別ドライブに置くのか)を参照 |
| 起動時に `warning: …games is a real directory` が出る | 以前に既定パスで C ドライブへ入れてしまっている | `…/HoYoPlay/games` の中身を `PETIT_GAME_DIR` に移し、空の `games` フォルダを消してから再起動すれば自動でリンクされる |
| 初回起動でしばらく無反応 | umu が Steam Linux Runtime をダウンロード中 | 終わるまで待つ。`logs/` か端末出力を見る |
| 固まって再起動できない | Wine のプロセスが残っている | `petitplanet.sh kill` で全部落とす |

もし画面フリーズを調べてみたいときは、リポジトリに入っている記録ツールが使えます。

```bash
tools/freeze-recorder.sh          # 動かしたまま再現して、終わったら Ctrl+C
```

`socat` と `jq` が必要で、Hyprland イベントと毎秒のウィンドウ状態・CPU・NVIDIA GPU 使用率（`nvidia-smi`）を `~/Games/PetitPlanet/logs/freeze-*.log` に書き出します。Wine 側のフォーカスイベントを見たいときは `petitplanet.sh trace` で起動します。

## こっちでは直せない既知の問題

外から直せない面倒な点がひとつあって、**入力メソッドの候補ウィンドウ**です。ゲーム内で文字入力自体はできますが、フルスクリーン時は候補ウィンドウが見えず、ウィンドウモードにすると画面の左上に張り付きます。

これは二つの問題が重なっています。フルスクリーンで見えないのは、ネイティブ Wayland では候補ウィンドウが fcitx5 のポップアップとして描かれるのに、Hyprland がフルスクリーンウィンドウの上に IME ポップアップを描画しないためです（[Hyprland #5399](https://github.com/hyprwm/Hyprland/issues/5399)）。「最大化扱いにしてゲームにはフルスクリーンだと思わせる」方法も試しましたが、候補は出るもののゲーム画面の一部が切れてしまい実用的ではありませんでした。

ウィンドウモードで左上に固定されるのは、`PROTON_LOG=+imm` でログを取ったところ、ゲームが入力欄の位置を伝える `ImmSetCompositionWindow` や `ImmSetCandidateWindow` を一度も呼んでいないせいでした。Wine 側に渡せる座標がないので、原点に置かれるしかありません。

なので今は、フルスクリーンでは普通に打ってスペースキーや数字キーで選び、どうしても候補一覧を見たいときだけ一時的にウィンドウモードに切り替えています。

## 自分の環境で試した結果

テスト環境：**Arch Linux（Omarchy）+ Hyprland 0.57（Wayland）+ RTX 3070（NVIDIA 620.73）+ 2560×1440（倍率 1.25）+ GE-Proton11-16 + umu-launcher 1.4.4 + HoYoPlay 1.20.1.392 + fcitx5**。

動作確認できた項目：Linux 側での HoYoPlay 展開とインストール、HoYoPlay の画面・お知らせ・通信、別ドライブへのゲームダウンロード、ゲーム起動・ログイン・プレイ、ネイティブ Wayland でのムービー後フリーズ解消、ゲーム内の fcitx5 中国語入力、Hyprland ルールによる HoYoPlay 下部の黒い帯の解消。

完璧じゃないのは上で書いた入力メソッドの候補ウィンドウだけです。

## 消したいとき

まずプロセスを止めてから、環境フォルダとゲームフォルダを消します（ゲーム側のパスはよく確認してから消してください）。

```bash
~/Games/PetitPlanet/petitplanet.sh kill
rm -rf ~/Games/PetitPlanet                 # 環境フォルダ
rm -rf /mnt/data/Games/PetitPlanet         # ゲーム本体（パスを要確認！）
rm -f ~/.local/share/applications/petitplanet.desktop \
      ~/.local/share/icons/hicolor/256x256/apps/petitplanet.png
# Hyprland ユーザーは ~/.config/hypr/petitplanet.lua と hyprland.lua の require 行も削除
```

`~/.local/share/umu` は他の umu ゲームとも共有しているので、他に umu ゲームがない場合だけ消してください。

## 免責事項

このプロジェクトは miHoYo / HoYoverse / COGNOSPHERE とは無関係です。公式の Windows クライアントを Linux で動かすための設定スクリプトを置いているだけで、ゲームファイルを含んだり改変したりはしていません。非公式環境でのプレイに伴うアカウント上のリスクは自己責任で判断してください。

## ライセンス

このリポジトリのスクリプトとドキュメントは [MIT](LICENSE) ライセンスで公開しています。第三者のコードは含まれていません。

以下のものはリポジトリに含まれておらず、`setup.sh` が公式配布元から取得するか自分で用意するもので、それぞれ元のライセンスに従います。

- [umu-launcher](https://github.com/Open-Wine-Components/umu-launcher)（GPL-3.0）
- [GE-Proton](https://github.com/GloriousEggroll/proton-ge-custom)（各コンポーネントのライセンスに従う）
- Steam Linux Runtime（umu がダウンロード）
- HoYoPlay と『星布谷地』ゲーム本体（miHoYo のプロプライエタリソフトウェア）

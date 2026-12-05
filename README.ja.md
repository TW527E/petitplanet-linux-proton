[简体中文](README.md) · [繁體中文](README.zh-TW.md) · [English](README.en.md) · **日本語**

# Linux で Proton を使って『星布谷地』（Petit Planet）を遊ぶ

> [!NOTE]
> これは **Linux** 向けで、Steam は使いません。Windows では公式インストーラをそのまま使ってください。
> このプロジェクトは miHoYo 公式のものではなく、ゲームのファイルも含みません。
> テスト環境は Hyprland（Wayland）+ NVIDIA GPU です。ほかのデスクトップ環境（GNOME、KDE など）や AMD／Intel GPU は未テストで、`hypr/petitplanet.lua` は Hyprland でしか使えません。

umu-launcher と GE-Proton を使い、Steam を介さずに miHoYo の HoYoPlay ランチャーと『星布谷地』を動かします。

- Proton、umu、Wine prefix はすべて一つのフォルダ（既定は `~/Games/PetitPlanet`）に置きます。Steam クライアントは不要で、prefix を他のゲームと共有しません。
- umu と GE-Proton はバージョンを固定し、チェックサムを検証します。システムや Steam の更新では変わりません。
- ゲームを別のドライブに置けます。HoYoPlay の既定のインストール先を、指定したディレクトリへのリンクにします。
- ランチャーとゲームは通常どおり HoYoPlay が更新します。
- 既定でネイティブ Wayland（winewayland）を使います。NVIDIA + XWayland でムービー後に画面が止まる問題を避けられ、入力メソッド（fcitx5）で日本語・中国語も入力できます。

> 現状：HoYoPlay、ゲームのダウンロード、ゲーム本体、ムービー、CJK 入力は実機で確認済みです。〈[テスト状況](#テスト状況)〉と〈[既知の制限](#既知の制限)〉を参照してください。

## ディレクトリ構成

```
~/Games/PetitPlanet/              ← PETIT_HOME（setup.sh が作成）
├── petitplanet.sh                ← ランチャー（このリポジトリからコピー）
├── petitplanet.env               ← パス設定（ゲームのディレクトリ、Proton のバージョン）
├── installer/HoYoPlay_install.exe
├── runtime/
│   ├── umu/umu-run               ← umu-launcher zipapp（固定バージョン）
│   └── GE-Proton11-16-x86_64/    ← GE-Proton（固定バージョン）
├── prefix/                       ← 専用の Wine prefix（drive_c はここ）
│   └── drive_c/Program Files/HoYoPlay/
│       └── games → /mnt/data/Games/PetitPlanet   ← ゲーム用ドライブへのリンク
└── logs/                         ← Proton のログ

/mnt/data/Games/PetitPlanet/      ← PETIT_GAME_DIR（ゲーム本体、数十 GB）
```

外に置かれるのは umu が自動でダウンロードする Steam Linux Runtime コンテナ（`~/.local/share/umu/steamrt4`、約 300 MB）だけで、すべての umu ゲームで共有されます。

### リポジトリの内容

| ファイル | 用途 |
|---|---|
| `setup.sh` | 環境を一括で構築する |
| `petitplanet.sh` | ランチャー（setup.sh が環境フォルダにコピーする） |
| `hypr/petitplanet.lua` | Hyprland のウィンドウルール |
| `applications/petitplanet.desktop` | アプリランチャー項目のテンプレート |
| `tools/freeze-recorder.sh` | デバッグ用：画面が止まる前後のウィンドウと GPU の状態を記録する |

## 必要なもの

| 項目 | 説明 |
|---|---|
| システム | x86_64 Linux、Vulkan ドライバ（NVIDIA プロプライエタリ / Mesa どちらでも可） |
| パッケージ | `curl`、`tar`、`7z`（`7zip` または `p7zip`）、`python3`。任意：`imagemagick`（メニューアイコンの生成） |
| 容量 | 環境に約 1.5 GB。ゲーム本体は別途（50 GB 以上を確保） |
| インストーラ | 公式サイトからダウンロードした `PetitPlanet_install_*.exe` |
| CJK 入力（任意） | `text-input-v3` に対応した Wayland コンポジタ + fcitx5 または ibus |

Arch / Omarchy：

```bash
sudo pacman -S --needed curl tar 7zip python imagemagick
```

## インストール手順

### 1. リポジトリと公式インストーラを用意する

```bash
git clone https://github.com/TW527E/petitplanet-linux-proton.git ~/Projects/petitplanet-linux-proton
cd ~/Projects/petitplanet-linux-proton
```

『星布谷地』の公式サイトから Windows 版インストーラ（`PetitPlanet_install_ua_xxxxxxxx.exe` のような名前）をダウンロードします。

### 2. setup.sh を実行する

```bash
./setup.sh --installer ~/Downloads/PetitPlanet_install_ua_xxxxxxxx.exe \
           --game-dir /mnt/data/Games/PetitPlanet
```

| オプション | 既定値 | 用途 |
|---|---|---|
| `--installer` | （初回は必須） | 公式インストーラのパス |
| `--home` | `~/Games/PetitPlanet` | 環境の置き場所 |
| `--game-dir` | `<home>/games` | ゲーム本体の置き場所（別ドライブでも可） |
| `--proton` | `GE-Proton11-16` | 別の GE-Proton リリースを使う |
| `--no-desktop` | | アプリランチャー項目を作らない |
| `--no-install` | | ランタイムだけ用意し、HoYoPlay はインストールしない |

処理の流れ：

1. umu-launcher の zipapp をダウンロードし、sha256 を検証する。
2. GE-Proton をダウンロードし、公式の `.sha512sum` で検証する。
3. `petitplanet.sh` を環境フォルダにコピーし、`petitplanet.env` を書き出す。
4. prefix を作成し、インストーラを Linux 側で展開して `C:\Program Files\HoYoPlay` に置く（理由は〈[公式インストーラを使わない理由](#公式インストーラを使わない理由)〉）。
5. HoYoPlay の `games` フォルダを `--game-dir` へのリンクにする。
6. アプリランチャー項目「星布谷地」とアイコンを作成する。

初回は umu が Steam Linux Runtime をダウンロードするため、数分かかります。

### 3.（Hyprland）ウィンドウルールを追加する

```bash
cp hypr/petitplanet.lua ~/.config/hypr/petitplanet.lua
echo 'require("hypr.petitplanet")' >> ~/.config/hypr/hyprland.lua
hyprctl reload && hyprctl configerrors
```

ルールの内容は二つです。

- HoYoPlay をフローティングにして中央に置く。HoYoPlay は固定サイズの CEF ウィンドウで、タイル表示されると上の部分しか描画されず、残りが黒くなります。
- メインウィンドウを内容のサイズに固定する。ネイティブ Wayland では、ウィンドウが内容より 30 px 高く作られ（HoYoPlay が描かないタイトルバーの分）、下に黒い帯が残ります。

**最初にファイル冒頭の `scale` を編集してください。** HoYoPlay が開くモニターの倍率（`hyprctl monitors` の `scale`）に合わせます。HoYoPlay の内容は常に 1280×720 物理ピクセルなので、ルールでは `1280/scale × 720/scale` の論理サイズに換算します。倍率 1.0 のモニターなら `1` にします。

> ルールは Hyprland の Lua 設定形式（現在の Omarchy の形式）で書いています。旧来の `hyprland.conf` では、おおよそ
> `windowrule = float, center, class:^(hyp\.exe)$` と `windowrule = size 1024 576, class:^(hyp\.exe)$, title:^(HoYoPlay)$` に相当します（構文はバージョンで異なるため、Hyprland wiki を確認してください）。

### 4. HoYoPlay を起動してゲームをダウンロードする

```bash
~/Games/PetitPlanet/petitplanet.sh
```

またはアプリランチャーから「星布谷地」を選びます。

1. **Get Game** を押し、利用規約は自分で読んで同意してください。
2. **インストール先は既定のまま**（`C:\Program Files\HoYoPlay\games\Petit Planet Game`）にします。このパスはすでに `--game-dir` にリンクされていて、空き容量の表示もそのドライブのものになります。
3. **Start Installation** を押して、ダウンロードが終わるのを待ちます。

> Wine のファイル選択ダイアログで別のドライブを選ばないでください。このダイアログは「ファイル」を選ぶもので空のフォルダは選べず、リンクを迂回するとゲームが C ドライブに入ってしまいます。

### 5. プレイする

ダウンロードが終わったら、HoYoPlay で **Start Game** を押します。

ログにアンチチートのカーネルドライバが読み込めない旨（`initDriver Failed` など）が出ますが、Wine は Windows のカーネルドライバを読み込めないため想定どおりです。ゲームはそのまま動きます。

## 普段の使い方

```bash
P=~/Games/PetitPlanet/petitplanet.sh
$P                 # HoYoPlay を起動
$P info            # パス、バージョン、Wayland モードを表示
$P kill            # この prefix のプロセスをすべて終了（固まったとき）
$P run some.exe    # 同じ prefix で別の exe を実行
$P tricks vcrun2022  # この prefix に winetricks のコンポーネントを入れる
$P install         # HoYoPlay を再インストール／修復（ダウンロード済みのゲームはそのまま）
$P trace           # Wine のフォーカスとウィンドウのイベントを記録しながら HoYoPlay を起動
```

### 環境変数

| 変数 | 既定 | 用途 |
|---|---|---|
| `PETIT_WAYLAND` | `1` | `0` で XWayland に戻す |
| `WAYLANDDRV_IME` | `1`（ネイティブ Wayland 時） | `0` で入力メソッド連携を無効にする |
| `PETIT_GAME_DIR` | `petitplanet.env` から | ゲームのディレクトリ |
| `PETIT_PROTON` | `petitplanet.env` から | 使用する Proton |

デバッグ時は `UMU_LOG=debug` か `PROTON_LOG=1` を付けると、ログが `~/Games/PetitPlanet/logs/` に書き出されます。

## 仕組みと設計判断

### なぜ umu-launcher なのか

[umu-launcher](https://github.com/Open-Wine-Components/umu-launcher) は Proton を Steam Linux Runtime コンテナ（pressure-vessel）の中で動かします。Steam 上とほぼ同じ環境になりますが、Steam を起動する必要はなく、prefix と Proton のバージョンも自分で決められます。システムの Wine（ローリングアップデートのたびに変わる）より安定し、Steam に非 Steam ゲームとして追加する方法より整理されています（Steam の compatdata に混ざりません）。

### なぜ GE-Proton を、しかもバージョン固定で使うのか

GE-Proton にはゲーム向けの追加修正とメディアコーデックが入っていて、umu もこれを前提にしています（`umu-run winetricks` には GE-Proton か UMU-Proton が必要）。固定するのは、動いている組み合わせを変えないためです。更新するときは `--proton` で新しいバージョンを指定します。古いバージョンは `runtime/` に残るので、`petitplanet.env` の `PETIT_PROTON` を変えれば戻せます。

### 公式インストーラを使わない理由

公式インストーラは Wine 上で「Failed to unzip file. Please try again.」と表示して失敗します。調べた結果：

- インストーラは同梱の `app.7z` と `7z.exe` を `%TEMP%` に取り出し、7z を呼んで展開します。
- 同じ prefix で同じ `7z.exe` を手動で実行して同じファイルを展開すると成功し、アーカイブ自体も壊れていません。
- つまり失敗しているのはインストーラ自身の外側の処理で、データや展開ツールではありません。

インストーラ自体が 7z コンテナなので（`7z l PetitPlanet_install_*.exe` で中身を一覧できます）、`petitplanet.sh install` は Linux 側で展開して本来の置き場所 `C:\Program Files\HoYoPlay` に置き、次の二つを補います。

- ルートの `launcher.exe`（バージョンフォルダからコピー。公式インストールの結果と同じ）。
- レジストリ値 `HKLM\...\Uninstall\HYP_1_0_global\InstallPath`。HoYoPlay はこれで自分の場所を見つけます。

こうしてできた HoYoPlay は公式インストールと同一で、その後も `HYUpdater` で自動更新されます。

### なぜリンクでゲームを別ドライブに置くのか

HoYoPlay の「インストール先を選択」は Wine のファイルダイアログを開きますが、これはファイルを選ぶもので空のフォルダは選べません。そこで、既定のパスそのものを目的のドライブ上に置きます。

```
C:\Program Files\HoYoPlay\games  →  /mnt/data/Games/PetitPlanet
```

Wine はリンクをたどるので、空き容量の表示も目的のドライブのものになります。さらに `petitplanet.sh` はこのディレクトリを `PRESSURE_VESSEL_FILESYSTEMS_RW` に加え、コンテナ内から必ず読み書きできるようにします。起動のたびにリンクを確認し、消えていれば作り直します。

> ゲーム用ドライブには Linux ネイティブのファイルシステム（ext4、btrfs、xfs）を使ってください。NTFS／exFAT は大文字小文字や権限の問題があり、Proton のゲームがよく不具合を起こします。
> HDD でも動きますが、読み込みやシーン切り替えは SSD より遅くなります。

### なぜ既定でネイティブ Wayland を使うのか

XWayland（Proton の既定）では、ムービーの終了後に画面が止まることがよくあり、別のワークスペースに切り替えて戻ると直りました。`tools/freeze-recorder.sh` で止まる前後の状態を記録すると：

- ゲームのプロセスは動き続けているのに、GPU 使用率が 0% に落ち、最後のフレームのまま止まっている。
- その間、ウィンドウのフォーカスや状態に変化はなく、フォーカスを失ってゲームが自分で一時停止したわけではない。
- ワークスペースを切り替えるとウィンドウが一度隠れて再表示され、XWayland が表示経路を作り直して画面が戻る。

つまり止まっているのは DXVK の swapchain が XWayland 経由で画面を出す部分です。テスト機は NVIDIA ドライバを使っています。winewayland（`PROTON_ENABLE_WAYLAND=1`）にすると Wine が XWayland を通さずに直接 Wayland コンポジタへ画面を渡すため、この問題は再発していません。

Proton が XWayland を既定にしているのは、winewayland がまだ新しく、一部の機能（入力メソッドなど）は明示的に有効にする必要があり、ゲームやランチャーによってはウィンドウの挙動がまだ完全には揃っていないためです。大半のゲームは XWayland で問題が出ません。このゲームはたまたま NVIDIA + XWayland の問題に当たるため、ここでは逆に Wayland を既定にし、必要なら `PETIT_WAYLAND=0` で戻せるようにしています。

二つのモードの実際の違い：

| | ネイティブ Wayland（既定） | XWayland（`PETIT_WAYLAND=0`） |
|---|---|---|
| ムービー後に画面が止まる | 再発していない | よく起きる。ワークスペースを切り替えると直る |
| CJK 入力 | fcitx5／ibus がそのまま使える（`WAYLANDDRV_IME=1`） | XIM の設定が別途必要（未テスト） |
| 入力メソッドの候補ウィンドウ | フルスクリーンでは非表示、ウィンドウモードでは左上 | 未テスト |
| HoYoPlay の下の黒い帯 | あり。〈手順 3〉のルールで直す | なし |
| お知らせポップアップの黒い枠 | 未確認 | あり |

ネイティブ Wayland にすると副作用が二つあり、どちらも対処済みです。

- 入力メソッド：winewayland の IME 対応（`zwp_text_input_v3`）は既定で無効です。ランチャーが `WAYLANDDRV_IME=1` を設定するので、fcitx5 / ibus でゲーム内に日本語・中国語を入力できます。
- HoYoPlay の下の黒い帯：ウィンドウが内容より 30 px 高いためで、〈手順 3〉のサイズルールで直します。

## 既知の制限

### 入力メソッドの候補ウィンドウ

日本語・中国語の入力はできますが、フルスクリーンでは候補ウィンドウが表示されず、ウィンドウモードでは候補ウィンドウが常にゲームウィンドウの左上に出ます。どちらもこのプロジェクトでは直せません。

- フルスクリーンで表示されない：ネイティブ Wayland では、候補ウィンドウは fcitx5 のポップアップで、コンポジタがゲームの上に重ねて描きます。Hyprland はフルスクリーンのウィンドウの上に入力メソッドのポップアップを描きません（[Hyprland #5399](https://github.com/hyprwm/Hyprland/issues/5399)）。「最大化しつつゲームにはフルスクリーンだと思わせる」状態にすると候補は出ますが、ゲーム画面の一部が切れてしまうので割に合いません。
- 左上に固定される：`PROTON_LOG=+imm` で入力中の様子を記録すると、ゲームは入力欄の位置を伝える `ImmSetCompositionWindow` / `ImmSetCandidateWindow` を一度も呼んでいません。Wine には入力メソッドに渡す位置がないため、候補はウィンドウの原点に置かれます。

実際の使い方：フルスクリーンのまま普通に入力し、スペースキーや数字キーで候補を選びます。候補一覧を見たいときは、一時的にウィンドウモードに切り替えてください。

## トラブルシューティング

| 症状 | 原因 | 対処 |
|---|---|---|
| インストーラが「Failed to unzip file」と表示する | 公式インストーラの展開処理が Wine 上で失敗する | `petitplanet.sh install` を使う（setup.sh は最初からこの方法） |
| HoYoPlay の上の部分しか描画されず、残りが黒い | ウィンドウがタイル表示されている | 〈手順 3〉のフローティングルールを追加し、HoYoPlay を再起動する（ルールは新しいウィンドウにだけ適用される） |
| HoYoPlay の下に黒い帯がある | ネイティブ Wayland ではウィンドウが内容より 30 px 高い | 〈手順 3〉のルールを追加し、`scale` がモニターの倍率と一致しているか確認する |
| ムービーの後に画面が止まり、ワークスペースを切り替えると直る | XWayland で動いている | `petitplanet.sh info` に `Wayland native` と出ているか確認する。XWayland と出る場合は、`PETIT_WAYLAND=0` が設定されていないか、Wayland セッションの外から起動していないかを確認する |
| 候補ウィンドウが出ない／左上に出る | Hyprland はフルスクリーンの上に IME ポップアップを描かない。ゲームが入力欄の位置を伝えない | ここでは直せない。〈[既知の制限](#既知の制限)〉を参照 |
| ゲーム内で日本語・中国語が入力できない | IME 連携が無効か、入力メソッドが動いていない | `info` に `IME=1` と出ているか、fcitx5／ibus が動いているかを確認する。XWayland モードでは XIM を別途設定する |
| 右下のお知らせポップアップに黒い枠が出る | XWayland モードでは Wine がピクセル単位の透明に対応していない | 見た目だけの問題なので、✕ をクリックして閉じる |
| インストール先に別のドライブを選べない | Wine のファイルダイアログは空のフォルダを選べない | 既定のパスのままにする。〈[なぜリンクを使うのか](#なぜリンクでゲームを別ドライブに置くのか)〉を参照 |
| `petitplanet: warning: …games is a real directory` | 以前、既定のパスで C ドライブにインストールしている | `…/HoYoPlay/games` の中身を `PETIT_GAME_DIR` に移し、空の `games` フォルダを削除してから起動し直すと、リンクが自動で作られる |
| 初回起動でしばらく反応がない | umu が Steam Linux Runtime をダウンロードしている | 終わるまで待つ。`logs/` かターミナルの出力を確認する |
| プロセスが固まって再起動できない | Wine のプロセスが終了していない | `petitplanet.sh kill` |

### 画面が止まる問題を報告する

```bash
tools/freeze-recorder.sh          # 起動したまま問題を再現し、Ctrl+C で止める
```

Hyprland のイベントに加えて、1 秒ごとにゲームウィンドウの状態、ゲームの CPU 使用率、GPU 使用率（NVIDIA、`nvidia-smi` を使用）を `~/Games/PetitPlanet/logs/freeze-*.log` に記録します。`socat` と `jq` が必要です。Wine 側のフォーカスイベントを見るには、`petitplanet.sh trace` で起動してください。

## テスト状況

テスト環境：Arch Linux（Omarchy）、Hyprland 0.57（Wayland）、RTX 3070（NVIDIA 620.73）、2560×1440 倍率 1.25、GE-Proton11-16、umu-launcher 1.4.4、HoYoPlay 1.20.1.392、fcitx5。

| 項目 | 状態 |
|---|---|
| HoYoPlay のインストール | ✅（Linux 側で展開） |
| HoYoPlay の画面、お知らせ、ネットワーク | ✅ |
| 別ドライブへのゲームのダウンロード | ✅ |
| ゲームの起動、ログイン、プレイ | ✅ |
| ムービー後に止まらない | ✅（ネイティブ Wayland） |
| ゲーム内の中国語入力（fcitx5） | ✅ |
| 入力メソッドの候補ウィンドウ | ⚠️ フルスクリーンでは非表示、ウィンドウモードでは左上（〈[既知の制限](#既知の制限)〉参照） |
| HoYoPlay に黒い帯が出ない | ✅（Hyprland のサイズルール） |

## アンインストール

```bash
~/Games/PetitPlanet/petitplanet.sh kill
rm -rf ~/Games/PetitPlanet                 # 環境
rm -rf /mnt/data/Games/PetitPlanet         # ゲーム本体（パスを確認すること！）
rm -f ~/.local/share/applications/petitplanet.desktop \
      ~/.local/share/icons/hicolor/256x256/apps/petitplanet.png
# Hyprland：~/.config/hypr/petitplanet.lua と hyprland.lua の require の行を削除
```

`~/.local/share/umu` はすべての umu ゲームで共有されているので、他に umu ゲームがない場合だけ削除してください。

## 免責事項

このプロジェクトは miHoYo / HoYoverse / COGNOSPHERE とは無関係です。公式の Windows クライアントを Linux で動かすための設定スクリプトを提供するだけで、ゲームのファイルを含んだり変更したりはしません。公式にサポートされていないプラットフォームでのプレイは、アカウントへの影響も含めて自己責任でお願いします。

## ライセンス

このリポジトリのスクリプトとドキュメントは [MIT](LICENSE) ライセンスで公開しています。他人のコードは含んでいません。

以下はどれもリポジトリに含まれていません。`setup.sh` が公式の配布元からダウンロードするか、自分で用意するもので、それぞれ元のライセンスに従います。

- [umu-launcher](https://github.com/Open-Wine-Components/umu-launcher)（GPL-3.0）
- [GE-Proton](https://github.com/GloriousEggroll/proton-ge-custom)（各コンポーネントのライセンスに従う）
- Steam Linux Runtime（umu がダウンロード）
- HoYoPlay と『星布谷地』のゲーム本体（miHoYo のプロプライエタリソフトウェア）

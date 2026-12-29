# FableSpindle

日本語の小説をローカルで執筆・整理・出版する Linux 用アプリです。執筆・保存・書き出しにはモデルが不要です。一般向けの正式版はまだありません。試験中の版には合成データを使ってください。

初めての方は [配布元の確認とインストール](docs/install.md) から [モデルなしで最初の章を書く](docs/guide.md) へ進んでください。アプリ内では F1 で手引きとショートカットを開けます。[保存と復元](docs/backup.md)、[症状別の対処](docs/troubleshooting.md)、[長編と一括制作の実測](docs/performance.md) もオフラインで読めます。

## 対応環境と検証状況

配布候補の対象は Linux x86-64（x86-64-v3、AVX2 対応）、Wayland、AMD GPU です。CachyOS / Arch Linux 系向けの AppImage とシステム依存版を用意しています。OS 側のパッケージにさらに新しい命令セットが必要な場合があります。Ubuntu 24.04 は CI でソースのビルド、ディスプレイなしの試験、仮想 Wayland と日本語入力の回帰試験を行う環境です。X11 単独、他の CPU アーキテクチャ、他の GPU は未検証です。

- 画面には wl_compositor v4、wl_shm v1、xdg_wm_base v1、wl_seat v5、wl_data_device_manager v3、wp_cursor_shape_manager_v1 v1、zwp_text_input_manager_v3 v1、wp_fractional_scale_manager_v1 v1、wp_viewporter v1 以上が必要です。`wayland-info` でコンポジターの提供する版を確認できます。
- 日本語の表示には Noto Sans CJK JP と Noto Serif CJK JP を推奨します。Arch 系では `noto-fonts-cjk`、Ubuntu では `fonts-noto-cjk` を導入してください。日本語変換の検証対象は Fcitx5 と Mozc です。
- **Japanese text missing?** Install `noto-fonts-cjk` (Arch) or `fonts-noto-cjk` (Ubuntu), run `fablespindle --check-fonts` and restart. The check uses the actual fontconfig substitutes, including alternate Japanese fonts. 本文フォントを変更した場合は、環境設定から日本語を表示できる書体に戻せます。自動で設定を書き換えることはありません。
- 本体以外に Cairo、libxkbcommon、libsystemd、EGL、GLESv2、libarchive、libxml2、llama.cpp・ggml・mtmd が必要です。モデルなしの起動にも動的リンク先は必要です。マップは EGL が使えない場合にソフトウェア描画を使えます。
- 初期候補の AppImage は約14 MiB、pacman 版は約4 MiB（展開後約10 MiB）です。更新用の一時領域を含む本体の目安は100 MiBで、共有ライブラリ・フォント・作品・保存履歴・下書き・書き出し・バックアップの各複製分は別に確保してください。モデルを使う場合はそのファイルと作業領域も必要です。

| 用途 | 条件と確認範囲 |
| --- | --- |
| 執筆・保存 | 2026-12-29 に CachyOS、glibc 2.44、libxml2.so.16、libarchive.so.13、libcairo.so.2、libxkbcommon.so.0、libsystemd.so.0 で確認。Hyprland 0.57.2 の開発版のほか、仮想 Sway 1.12 で 0.1.0-dev（61847ad）の pacman 版と AppImage のメニュー起動、共通の本棚と二重起動時の案内を確認 |
| 日本語入力・読み上げ連携 | 仮想 Sway、Fcitx5・Mozc と AT-SPI の独立クライアントで、合成原稿・フォームの変換範囲、確定・取消、Undo・Redo、保存再開を検証。配布候補での物理キーボード、日本語音声による読み上げ操作は未確認 |
| 文章生成 | ローカルの対応 Gemma 4 GGUF と CPU バックエンドが必要。開発版で E2B IT Q4_K_M の CPU、AMD Radeon RX 9070 XT の Vulkan・HIP / ROCm による生成を確認。GPU は対応ドライバーと ggml モジュールが必要 |
| 画像入力 | 本体と組み合わせの合う mmproj が必要。開発版で E2B IT と BF16 のプロジェクターによる PNG・JPEG の人物候補を HIP で確認 |
| 意味検索 | 多言語 E5 の BERT・mean pooling モデルを CPU で使用。開発版で E5 small Q8_0 の埋め込みと再利用を確認 |

## 利用条件と問い合わせ

FableSpindle 本体と付属文書は [MIT License](LICENSE)（Copyright © 2026 sh4869221b）です。利用・改変・再配布時は著作権表示と許諾文を保持してください。無保証です。第三者のライブラリ、フォント、別途取得するモデルにはそれぞれの条件が適用されます。利用者の作品に本体のライセンスは適用されません。

[配布候補の構成と第三者通知](packaging/COMPONENTS.md) と [候補の判定・公開停止手順](docs/release.md) も確認できます。

通常の不具合は [GitHub Issues の報告フォーム](https://github.com/sh4869221b/fablespindle/issues/new?template=bug_report.md) へ。現在は最新の開発版で再現できる問題を対象とします。復旧代行や回答期限はお約束できません。

- **消失が疑われるときは、まず書き込みや再生成を止めてください。** 原本に復元・再取り込みをせず、アプリを閉じられる状態なら終了後に本棚と外部の作品フォルダーを別の場所へ複製します。未保存の入力がある場合は終了せず、先に別の場所へ退避してください。
- 公開してよい版・配布形式・環境と、架空の文章で再現する手順、期待した結果と実際の結果だけを記載してください。
- **非公開の相談窓口はありません。** 原稿、個人情報、DB、設定全体、プロンプト、生成履歴、モデル、個人を識別できる画像やログは受け付けません。機密性のある詳細は送信せず、公開可能な内容に置き換えられなければ投稿を控えてください。

更新前の退避や障害時は [バックアップと復元の手順](docs/backup.md) を確認してください。旧版で新しい本棚を直接開かないでください。

## 開発状況

- [実装 Issue と依存関係](https://github.com/sh4869221b/fablespindle/issues)
- [フェーズ別のマイルストーン](https://github.com/sh4869221b/fablespindle/milestones)
- [開発ロードマップ（仮日程）](https://github.com/users/sh4869221b/projects/2/views/2)

## Linux x86-64 でのビルドと起動

[Blood 0.0.26](https://github.com/anomalyco/blood/releases/tag/v0.0.26) を PATH に追加し、[Linux CI](.github/workflows/linux.yml) と同じネイティブ依存パッケージと [llama.cpp b13368](https://github.com/ggml-org/llama.cpp/releases/tag/b13368) の共有ライブラリを用意します。共有ライブラリはリンク時と実行時の両方で参照できるようにしてください。

リポジトリのルートで次のコマンドを実行します。アプリの起動には Wayland セッションが必要です。

```sh
blood pkg fetch
blood --frozen check
mkdir -p .blood
blood --frozen build app.main -o .blood/fablespindle
./.blood/fablespindle
```

コミット済みのソースから版とビルド元を埋め込むには `bash packaging/build.sh` を使います。作業中の変更を直接 `blood build` した場合は、誤ったコミットを表示しないよう `source (commit unknown)` と表示します。開発版には `-dev` が付きます。配布物のビルドと照合は [候補の判定手順](docs/release.md) を参照してください。

`./.blood/fablespindle --version` と `--help` は本棚も画面も開きません。画面では Ctrl+K →「FableSpindle について・版情報」を選び、Ctrl+C で版情報をコピーします。通常は引数なしで起動してください。`./.blood/fablespindle -- "原稿 本文.md"` のように1件だけ渡すと、元ファイルを編集せず、新しい作品に取り込むための確認画面が開きます。UTF-8 の TXT・Markdown、EPUB、作品パッケージ（.fspkg）に対応します。

環境設定では本文とは独立して操作部を 100%、125%、150% に変更できます。読み上げ連携の状態を確認し、未接続の場合は読み上げサービスを起動して Ctrl+K →「読み上げ連携を再試行」を選択します。AT-SPI の位置取得はウィンドウ内の論理ピクセルで対応しています。[配布候補の日本語入力・読み上げ確認手順](docs/accessibility-test.md) で実機試験の内容を確認できます。

画面が開かなければ端末から起動し、最初に表示されたエラーを確認してください。`WAYLAND_DISPLAY` 未設定なら Wayland セッションでログインし、接続できない場合はそのセッションの端末で `XDG_RUNTIME_DIR` とソケットの存在・権限を確認します。プロトコル名が表示された場合は `wayland-info` と上表を比較し、必要な版が揃う環境で再試行します。これらの問題で本棚を削除したり復元したりする必要はありません。

### 依存を分離してソースからビルドする

Arch 系のシステム導入では `base-devel clang git curl cairo libxkbcommon systemd-libs libglvnd libarchive libxml2 noto-fonts-cjk` と互換の `llama-cpp ggml` を用意します。AMD GPU を利用する場合のみドライバーと `ggml-vulkan` または `ggml-hip` も必要です。Ubuntu 24.04 の開発パッケージは `build-essential clang git curl libcairo2-dev libxkbcommon-dev libsystemd-dev libegl-dev libgles-dev libarchive-dev libxml2-dev fonts-noto-cjk unzip` です。次の手順は両環境とも同じです。空のディレクトリへ検証済みの Blood 0.0.26 と llama.cpp b13368 の CPU 版を展開します。システム全体のライブラリ設定は変えません。

```sh
deps=$(mktemp -d)
packaging/fetch.sh "$deps"
export PATH="$deps/blood:$PATH"
export LIBRARY_PATH="$deps/llama"
export LD_LIBRARY_PATH="$deps/llama"
blood --version
blood pkg fetch
git diff --exit-code -- package.lock
blood --frozen check
blood --frozen lint
bash packaging/build.sh
blood --frozen build inference.main -o .blood/inference-probe
packaging/check-abi.sh "$deps/headers" "$deps/llama" .blood/fablespindle
.blood/inference-probe --devices
.blood/fablespindle --help
.blood/fablespindle
```

- ビルド時の `cannot find -lllama` は `LIBRARY_PATH` と `libllama.so` を確認します。起動前に `ldd .blood/fablespindle` で `not found` や別のインストールの混在がないか確認します。実行時の検索先は `LD_LIBRARY_PATH` です。新しい端末では同じ展開先を再指定してください。
- CPU のモジュールと GPU のモジュールは別に読み込みます。モデル画面か環境設定の「CPU・Vulkan・HIP の実行先を確認」で番号と名前を調べ、実行先を自分で選びます。CPU のみの構成で GPU が検出されなくても執筆できます。共有ライブラリを別の版から個別にコピーしないでください。
- 通常起動で合成作品を作り、保存・終了・再開してください。実推論には利用条件を確認した GGUF を別途用意します。Blood のネイティブ試験では子プロセスに `LD_LIBRARY_PATH` が渡らないため、テストには互換ライブラリをパッケージで導入した環境か、隔離した [Linux CI](.github/workflows/linux.yml) を使います。システム導入時の全試験は `BLOOD_NO_VERDICT_CACHE=1 blood --frozen test --timeout=120` です。
- EPUB の規格検査と配布候補での読書環境の確認は [EPUB 検証手順](docs/epub-validation.md) に従います。
- 依存更新では workspace.blood、package.lock、packaging/fetch.sh、ABI 検査、CI の版を揃えます。取得失敗、途中終了、照合エラー時は展開を中止し、出所と版を確認して新しい空フォルダーでやり直します。

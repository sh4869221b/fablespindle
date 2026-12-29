# FableSpindle

日本語の小説をローカルで執筆・整理・出版する Linux 用アプリです。執筆・保存・書き出しにはモデルが不要です。一般向けの正式版はまだありません。試験中の版には合成データを使ってください。

## 対応環境と検証状況

配布候補の対象は Linux x86-64（x86-64-v3、AVX2 対応）、Wayland、AMD GPU です。まず CachyOS / Arch Linux 系で、AppImage とシステム依存版を検証します。Ubuntu 24.04 は CI でソースのビルド・ディスプレイなしの試験を行う環境です。X11 単独、他の CPU アーキテクチャ、他の GPU は未検証です。

- 画面には wl_compositor v4、wl_shm v1、xdg_wm_base v1、wl_seat v5、wl_data_device_manager v3、wp_cursor_shape_manager_v1 v1、zwp_text_input_manager_v3 v1、wp_fractional_scale_manager_v1 v1、wp_viewporter v1 以上が必要です。`wayland-info` でコンポジターの提供する版を確認できます。
- 日本語の表示には Noto Sans CJK JP と Noto Serif CJK JP を推奨します。Arch 系では `noto-fonts-cjk`、Ubuntu では `fonts-noto-cjk` を導入してください。日本語変換の検証対象は Fcitx5 と Mozc です。
- 本体以外に Cairo、libxkbcommon、libsystemd、EGL、GLESv2、libarchive、libxml2、llama.cpp・ggml・mtmd が必要です。モデルなしの起動にも動的リンク先は必要です。マップは EGL が使えない場合にソフトウェア描画を使えます。
- 開発ビルドの実行ファイルは約9 MiBです。共有ライブラリとフォントのほか、作品・保存履歴・下書き・書き出し・バックアップの各複製分を別に確保してください。モデルを使う場合はそのファイルと作業領域も必要です。一律の推奨空き容量やメモリ量は未確定です。

| 用途 | 条件と確認範囲 |
| --- | --- |
| 執筆・保存 | 2026-12-29 の開発版で CachyOS、Hyprland 0.57.2、glibc 2.44、libxml2.so.16、libarchive.so.13、libcairo.so.2、libxkbcommon.so.0、libsystemd.so.0 で起動・終了を確認。配布版での実キーボード入力は検証中 |
| 文章生成 | ローカルの対応 Gemma 4 GGUF と CPU バックエンドが必要。開発版の推論プローブで E2B Q4_K_M の CPU と AMD HIP / ROCm による構造化生成を確認。GPU は対応するドライバーと ggml モジュールが必要。Vulkan は別途検証 |
| 画像入力 | 本体と組み合わせの合う mmproj が必要。配布候補では未検証 |
| 意味検索 | 多言語 E5 の BERT・mean pooling モデルを CPU で使用。開発版で E5 small Q8_0 の埋め込みと再利用を確認 |

## 利用条件と問い合わせ

FableSpindle 本体と付属文書は [MIT License](LICENSE)（Copyright © 2026 sh4869221b）です。利用・改変・再配布時は著作権表示と許諾文を保持してください。無保証です。第三者のライブラリ、フォント、別途取得するモデルにはそれぞれの条件が適用されます。利用者の作品に本体のライセンスは適用されません。

通常の不具合は [GitHub Issues の報告フォーム](https://github.com/sh4869221b/fablespindle/issues/new?template=bug_report.md) へ。現在は最新の開発版で再現できる問題を対象とします。復旧代行や回答期限はお約束できません。

- **消失が疑われるときは、まず書き込みや再生成を止めてください。** 原本に復元・再取り込みをせず、アプリを閉じられる状態なら終了後に本棚と外部の作品フォルダーを別の場所へ複製します。未保存の入力がある場合は終了せず、先に別の場所へ退避してください。
- 公開してよい版・配布形式・環境と、架空の文章で再現する手順、期待した結果と実際の結果だけを記載してください。
- **非公開の相談窓口はありません。** 原稿、個人情報、DB、設定全体、プロンプト、生成履歴、モデル、個人を識別できる画像やログは受け付けません。機密性のある詳細は送信せず、公開可能な内容に置き換えられなければ投稿を控えてください。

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

コミット済みのソースから版とビルド元を埋め込むには `bash packaging/build.sh` を使います。作業中の変更を直接 `blood build` した場合は、誤ったコミットを表示しないよう `source (commit unknown)` と表示します。開発版には `-dev` が付きます。

`./.blood/fablespindle --version` と `--help` は本棚も画面も開きません。画面では Ctrl+K →「FableSpindle について・版情報」を選び、Ctrl+C で版情報をコピーします。通常は引数なしで起動してください。`./.blood/fablespindle -- "原稿 本文.md"` のように1件だけ渡すと、元ファイルを編集せず、新しい作品に取り込むための確認画面が開きます。UTF-8 の TXT・Markdown、EPUB、作品パッケージ（.fspkg）に対応します。

画面が開かなければ端末から起動し、最初に表示されたエラーを確認してください。`WAYLAND_DISPLAY` 未設定なら Wayland セッションでログインし、接続できない場合はそのセッションの端末で `XDG_RUNTIME_DIR` とソケットの存在・権限を確認します。プロトコル名が表示された場合は `wayland-info` と上表を比較し、必要な版が揃う環境で再試行します。これらの問題で本棚を削除したり復元したりする必要はありません。

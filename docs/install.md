# Linux への導入・更新・削除

正規の案内先は [FableSpindle の GitHub Releases](https://github.com/sh4869221b/fablespindle/releases) です。一般向け正式版はまだありません。開発版・試験版のファイルは、消えても支障のない合成作品に限って使ってください。開発版のファイル名を例示します。実際に入手する版、元コミット、対象 OS とサイズは必ず版の案内と照合します。

## 入手前に確認すること

CachyOS / Arch Linux 系の x86-64、Wayland、AMD GPU を対象とします。CPU は x86-64-v3 以上で、OS パッケージ側がさらに新しい命令セットを要求する場合はそちらも必要です。通常の執筆にはモデルも推論用 GPU モジュールも要りません。実測したライブラリの世代、必須の Wayland 拡張、制約は [README](../README.md) にあります。AppImage もすべての Linux で動くわけではありません。

- 初期の試験候補は AppImage が約14 MiB、システム版のアーカイブが約4 MiB、システム版導入後は約10 MiB でした。更新時の新旧ファイル・一時展開のため本体だけで 100 MiB 以上の空きを目安にします。依存パッケージ、フォント、ユーザーのデータは別です。
- 作品フォルダー、履歴と素材、書き出し、下書き、別媒体への退避にも空き容量が要ります。モデルは使うものだけ別途用意します。[用途別の容量例](guide.md)を参考にしてください。
- AppImage とシステム版のメニュー登録はどちらか一方にします。デスクトップの既定のファイル関連付けは変更しません。

## 配布元と内容を照合する

公開版では版の案内、同じ版の2形式のファイル、`build.txt`、`inputs.txt`、`COMPONENTS.md`、`SHA256SUMS`、`release.txt` と `release.txt.asc` を同じ空の場所に揃えます。署名者はリポジトリ管理者 sh4869221b です。**信頼済みの配布鍵と署名がないものは正規版と判断できません。** 現在は一般向けの鍵も正式な署名付き配布物もありません。

配布ファイルとは独立に確認した管理者の公開鍵を含む専用の GnuPG 鍵束と、信頼するソース版の検証コマンドを使います。ダウンロードした未確認のプログラムを検証のために実行しないでください。以下で VERSION と COMMIT は版の案内の値に置き換えます。

```sh
packaging/verify.sh /path/to/downloads VERSION COMMIT /path/to/trusted-maintainer.gpg
```

このコマンドは GnuPG の gpgv と coreutils を使い、署名、配布版、元コミット、合否、サイズと全ファイルの SHA-256 をオフラインで照合します。手動では `gpgv --keyring /path/to/trusted-maintainer.gpg release.txt.asc release.txt` の成功後に `sed -n '2p' release.txt | sha256sum -c -`、次に `sha256sum -c SHA256SUMS` を実行し、版・コミット・各判定・ファイル名とサイズを正規の案内と見比べます。欠落、別版の混在、未確認の鍵、不一致や公開停止のお知らせがあれば実行を中止し、正規の案内を再確認してください。

## AppImage を使う

パッケージマネージャーで実行時依存を揃えます。システムの一部だけを古い版に戻さないでください。

```sh
sudo pacman -S --needed bash coreutils grep glibc libgcc libstdc++ libgomp cairo libxkbcommon systemd-libs libglvnd libarchive libxml2 noto-fonts-cjk
chmod +x ./FableSpindle-0.1.0-dev-linux-x86_64.AppImage
./FableSpindle-0.1.0-dev-linux-x86_64.AppImage --version
./FableSpindle-0.1.0-dev-linux-x86_64.AppImage --check-fonts
./FableSpindle-0.1.0-dev-linux-x86_64.AppImage
```

AppImage は本体、llama.cpp、ggml、mtmd と CPU モジュールを含みます。FUSE マウントが使えない場合はファイル名の直後に `--appimage-extract-and-run` を足します。メニューに登録するときはファイルを常設場所へ移動し、その場所から `--install-menu` を付けて実行します。別の場所に移した場合も同じ操作で登録先を更新できます。実行中はファイルの移動・差し替えを避けてください。

メニューを解除するには同じファイルを `--remove-menu` 付きで実行します。起動項目は XDG_DATA_HOME 配下の `applications/fablespindle.desktop`、アイコンは `icons/hicolor/scalable/apps/fablespindle-appimage.svg` です。XDG_DATA_HOME の既定値は `~/.local/share` です。ファイルを先に消してしまったときは再取得・照合後に解除できます。

## pacman でシステム版を導入する

システム版は配布物の実行ファイルと、パッケージマネージャーのライブラリを使用します。依存の一覧を確認し、対象の版が揃う環境で実行します。`llama-cpp 1.2.0` と `ggml 1.3.0` の組み合わせが必要です。別の世代しかない場合は無理に導入せず、互換のある AppImage または新しい配布案内を確認してください。

```sh
pacman -Qip ./fablespindle-0.1.0_dev-1-x86_64.pkg.tar.zst
sudo pacman -U ./fablespindle-0.1.0_dev-1-x86_64.pkg.tar.zst
fablespindle --version
fablespindle --check-fonts
fablespindle
```

デスクトップメニューで「FableSpindle」を検索しても同じ本棚を開けます。アプリを管理者として起動する必要はありません。説明は `/usr/share/doc/fablespindle`、権利表記は `/usr/share/licenses/fablespindle` にあります。AppImage の場合は照合済みのファイルを空の作業場所で `--appimage-extract` 付きで実行すると、`squashfs-root/usr/share` にあります。

## どちらの形式でも

- 日本語入力には Fcitx5 と Mozc を導入し、コンポジターで入力メソッドを有効にします。読み上げには同じセッションで AT-SPI と日本語の音声環境が必要です。物理キーボードと音声による確認は未完了です。
- AMD GPU 推論を使う場合だけ、対応する AMD ドライバーと同じ世代の `ggml-vulkan` または `ggml-hip` を追加します。デバイスが表示されることと、モデルを実際にロードできることは別です。使いたい経路を自分で指定します。
- 初回は[最初の章を書く](guide.md)の手順でモデルなしの保存・再開を試してください。起動できなければ[症状別の案内](troubleshooting.md)を参照してください。

## 更新、削除と再導入

1. すべてのウィンドウで保存完了を確認し、処理を停止して終了します。再開に必要な章、保留中のジョブとモデルの登録先を確認し、[本棚全体を別媒体へ退避](backup.md)します。移行前の退避物と旧実行ファイルは動作確認まで保持します。
2. 新しい版は別の場所で取得・照合し、版ごとの保存形式を確認します。AppImage は新ファイルの登録をやり直し、システム版は確認済みの新パッケージを `pacman -U` で導入します。更新や削除の途中で起動しないでください。失敗したら版と依存を揃え直し、作業が完了してから本棚を開きます。
3. 通常の削除では、AppImage はメニューを解除して該当ファイルだけをごみ箱に移します。システム版は `sudo pacman -R fablespindle` を使います。共有ライブラリ、作品、外部モデル、索引、設定、出力とバックアップは削除対象にしません。
4. 再導入で同じユーザーと本棚の場所を使えば元のデータを再利用できます。作品・旧版・索引の整理は[別の手順](backup.md)です。更新後の本棚を旧版で開かず、更新前の複製を別の場所へ戻してください。

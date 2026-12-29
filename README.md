# FableSpindle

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

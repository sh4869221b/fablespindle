# 配布候補の構成

- 本体とデスクトップ用アイコンは FableSpindle の MIT License です。版・ビルド元・OS と依存は build.txt、取得元と照合値は inputs.txt に記録します。
- [Blood 0.0.26](https://github.com/anomalyco/blood/tree/v0.0.26) のランタイム、標準ライブラリと build.txt に記録されたパッケージ（bsqlite、sql、sql.sqlite、画像検査を含む版では image）が実行ファイルに入ります。MIT 許諾文、第三者通知と Unicode の許諾文は licenses/fablespindle/blood に収録します。画像処理に使う image-rs 由来の処理は第三者通知も確認してください。
- AppImage は [llama.cpp b13368](https://github.com/ggml-org/llama.cpp/tree/b13368) の libllama、libggml、libggml-base、libmtmd、x64 CPU モジュールを含みます。MIT 許諾文は llama.cpp.txt です。システム版はパッケージマネージャーから導入します。
- 同じ llama.cpp ソース版が取り込む Wuffs、miniaudio、JSON for Modern C++、ハッシュ処理の第三者通知は llama.cpp フォルダーに同梱します。各部品の独自の許諾文を参照してください。
- AppImage のみ [type2-runtime](https://github.com/AppImage/type2-runtime/tree/fedfad51acc2860b2916a1eef32ba4a500ff31ef) を利用します。appimage フォルダーにライセンス、静的リンクされる部品の通知とランタイムのソース、依存の libfuse 3.15.0 と squashfuse 0.5.2 のソースを収録します。libfuse の変更はランタイム上流の patches/libfuse を参照してください。同梱ソースの BUILD.md と scripts/common/install-dependencies.sh に再リンク手順があります。ライブラリの変更とそのデバッグのための解析を妨げません。
- OS の glibc、GUI 描画・入力・読み上げ・書庫・XML 用共有ライブラリ、ドライバー、GPU モジュール、フォント、モデルは同梱しません。各配布元の条件を確認してください。モデルと作品は利用者が管理します。

許諾文はインストール先の usr/share/licenses/fablespindle にあります。AppImage は --appimage-extract で展開できます。

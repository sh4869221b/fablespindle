#!/usr/bin/env bash
# Read clang's C layouts without building a native helper.
set -euo pipefail
headers=${1:?llama.cpp source root}
lib=$(realpath "${2:?library directory}")
binary=${3:?path to native binary}
layouts=$(printf '#include <llama.h>\n#include <mtmd.h>\n#include <mtmd-helper.h>\n' |
    clang -x c -fsyntax-only -Xclang -fdump-record-layouts-complete -I"$headers/include" -I"$headers/ggml/include" -I"$headers/tools/mtmd" -)
layout() {
    local name=$1 size=$2 align=$3 record
    shift 3
    record=$(awk -v type="$name" '/^ *0 \| struct /{take=($4==type)} take{print} /sizeof=/{take=0}' <<<"$layouts")
    grep -Fq "[sizeof=$size, align=$align]" <<<"$record" || { echo "$name: ABI size/alignment mismatch" >&2; exit 1; }
    for pair in "$@"; do
        grep -Eq "^ *${pair%:*} [|] +.* ${pair#*:}$" <<<"$record" || { echo "$name: wrong offset for $pair" >&2; exit 1; }
    done
}
layout llama_model_params 80 8 16:n_gpu_layers 40:tensor_split 48:progress_callback 56:progress_callback_user_data
layout llama_context_params 176 8 28:n_threads 44:pooling_type 88:cb_eval 144:embeddings 168:ctx_other
layout llama_sampler_chain_params 1 1
layout gguf_init_params 16 8 8:ctx
layout mtmd_context_params 96 8 20:n_threads 48:image_min_tokens 80:progress_callback
layout mtmd_input_text 24 8
layout mtmd_helper_video_init_params 48 8
layout mtmd_helper_init_opt 56 8
layout mtmd_helper_bitmap_wrapper 16 8
layout mtmd_helper_media_meta 24 4
dependencies=$(ldd "$binary")
libraries=()
for target in libllama.so.1.2.0 libggml.so.1.3.0 libggml-base.so.1.3.0 libmtmd.so.1.2.0; do
    soname=${target%.*.*}
    path=$(awk -v n="$soname" '$1==n {sub(/^.*=> /,"");sub(/ \(0x.*$/,"");print}' <<<"$dependencies")
    [[ -f "$lib/$target" && "$path" -ef "$lib/$target" ]] || { echo "$target: missing or loaded from a different installation" >&2; exit 1; }
    libraries+=("$lib/$target")
done
symbols=$(nm -D --defined-only "${libraries[@]}" | awk '{print $3}')
required=$(sed -nE 's/.* = "((ggml|gguf|llama|mtmd)_[^"]+)".*/\1/p' probes/inference/llama.blood)
while read -r symbol; do
    grep -Fxq "$symbol" <<<"$symbols" || { echo "missing symbol: $symbol" >&2; exit 1; }
done <<<"$required"
echo "llama.cpp b13368: CPU, embedding and mtmd ABI checked"

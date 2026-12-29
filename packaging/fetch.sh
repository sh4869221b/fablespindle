#!/usr/bin/env bash
# Check all release inputs before extracting any of them.
set -euo pipefail
root=${1:?Specify a new staging directory}
mkdir -p "$root"
cd "$root"
fetch() {
    local name=$1 url=$2 expected=$3
    if [[ ! -f "$name" ]]; then
        curl --fail --silent --show-error --location --proto '=https' "$url" -o "$name.part" || {
            code=$?
            if [[ $code == 18 ]]; then echo "$name: incomplete transfer" >&2
            else echo "$name: download failed ($code)" >&2; fi
            exit "$code"
        }
        mv -- "$name.part" "$name"
    fi
    printf '%s  %s\n' "$expected" "$name" | sha256sum --check - || { echo "$name: checksum mismatch" >&2; exit 1; }
    printf '%s %s %s\n' "$name" "$expected" "$url" >> inputs.txt
}
: > inputs.txt
fetch blood.tar.gz https://github.com/anomalyco/blood/releases/download/v0.0.26/blood-0.0.26-linux-x86_64.tar.gz 48d8559540831112ae35d5699db990eec5176566eee8e3ac29505fd34e62c1e6
fetch llama.tar.gz https://github.com/ggml-org/llama.cpp/releases/download/b13368/llama-b13368-bin-ubuntu-x64.tar.gz 20bc773e5520fd593df1cd7f51d9845f4b7e565296fbda940db739727358ba83
fetch headers.tar.gz https://codeload.github.com/ggml-org/llama.cpp/tar.gz/7b923e60af99239b876f33c192b736623ab573cf f9de435f3b356d0be32198a3db551c100dcf2f6a4c85afb9c0f69a986a422fc0
if [[ ${2:-} == appimage ]]; then
    fetch appimagetool https://github.com/AppImage/appimagetool/releases/download/continuous/appimagetool-x86_64.AppImage e8c1169c4af66c3184d7ee110713d4be04befe671fa358e2c1591ee840553b03
    fetch runtime https://github.com/AppImage/type2-runtime/releases/download/continuous/runtime-x86_64 617aa77314d57c8b8e4fae9c3f0b35af7b30d5529cb69e98f64f92510ed98a46
    fetch runtime-source.tar.gz https://codeload.github.com/AppImage/type2-runtime/tar.gz/fedfad51acc2860b2916a1eef32ba4a500ff31ef e27ea3c837e9c660e1a9a2993b673ae93bbb53077330efba8654031e302d4e8e
    fetch fuse.tar.xz https://github.com/libfuse/libfuse/releases/download/fuse-3.15.0/fuse-3.15.0.tar.xz 70589cfd5e1cff7ccd6ac91c86c01be340b227285c5e200baa284e401eea2ca0
    fetch squashfuse.tar.gz https://codeload.github.com/vasi/squashfuse/tar.gz/refs/tags/0.5.2 db0238c5981dabbd80ee09ae15387f390091668ca060a7bc38047912491443d3
    chmod +x appimagetool runtime
fi
mkdir blood llama headers
tar xzf blood.tar.gz -C blood
tar xzf llama.tar.gz --strip-components=1 -C llama
tar xzf headers.tar.gz --strip-components=1 -C headers --wildcards '*/include/llama.h' '*/ggml/include/*.h' '*/tools/mtmd/*.h'

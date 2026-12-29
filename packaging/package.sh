#!/usr/bin/env bash
# Build both candidates from one revision. Never pick up local models or settings.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
revision=$(git rev-parse HEAD)
version=$(git show HEAD:app/launch.blood | sed -n 's/^priv const VERSION:str = "\([^"]*\)"/\1/p')
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+(-[a-z0-9.]+)?$ ]]
out="$PWD/.blood/dist/$revision"
[[ ! -e "$out" ]] || { echo 'This candidate already exists.' >&2; exit 1; }
mkdir -p .blood/dist
work=$(mktemp -d "$PWD/.blood/dist/.stage.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
mkdir "$work/result" "$work/source"
git archive "$revision" LICENSE README.md docs packaging | tar x -C "$work/source"
scripts="$work/source/packaging"
deps="$work/deps"
if [[ $# == 1 ]]; then
    mkdir "$deps"
    cp "$1"/{blood.tar.gz,llama.tar.gz,headers.tar.gz,appimagetool,runtime,runtime-source.tar.gz,fuse.tar.xz,squashfuse.tar.gz} "$deps/"
fi
"$scripts/fetch.sh" "$deps" appimage
export PATH="$deps/blood:$PATH"
export LIBRARY_PATH="$deps/llama"
export BLOOD_TOOLCHAIN_AUTO=0
export SOURCE_DATE_EPOCH
SOURCE_DATE_EPOCH=$(git show -s --format=%ct HEAD)
desktop-file-validate "$scripts/fablespindle.desktop"
LD_LIBRARY_PATH="$deps/llama" "$scripts/build.sh"
app=.blood/fablespindle
LD_LIBRARY_PATH="$deps/llama" "$app" --version | grep -F "$revision"
LD_LIBRARY_PATH="$deps/llama" "$scripts/check-abi.sh" "$deps/headers" "$deps/llama" "$app"
system="$work/system"
share="$system/usr/share"
docs="$share/doc/fablespindle"
licenses="$share/licenses/fablespindle"
install -Dm755 "$app" "$system/usr/bin/fablespindle"
install -Dm644 "$scripts/fablespindle.desktop" "$share/applications/fablespindle.desktop"
install -Dm644 "$scripts/fablespindle.svg" "$share/icons/hicolor/scalable/apps/fablespindle.svg"
mkdir -p "$docs" "$licenses/blood"
cp -a "$work/source"/{README.md,LICENSE,docs} "$docs/"
install -m644 "$work/source/LICENSE" "$licenses/LICENSE"
install -m644 "$deps/blood"/{LICENSE,THIRD-PARTY-NOTICES.md,UNICODE-LICENSE.txt} "$licenses/blood/"
install -Dm644 "$scripts/COMPONENTS.md" "$docs/packaging/COMPONENTS.md"
install -m755 "$scripts/verify.sh" "$docs/packaging/"
cp "$deps/inputs.txt" "$docs/"
{
    echo "FableSpindle $version $revision linux-x86_64"
    echo "blood --frozen build app.main --release"
    blood --version
    clang --version | head -1
    cat /etc/os-release
    git show "$revision:package.lock"
    pacman -Q glibc libxml2 libarchive cairo libxkbcommon libglvnd systemd-libs llama-cpp ggml
    LD_LIBRARY_PATH="$deps/llama" ldd "$app" | awk '{print $1}' | sort
} > "$docs/build.txt"
cp "$docs/build.txt" "$work/result/"
"$scripts/check-abi.sh" "$deps/headers" /usr/lib "$app"
sed "s/^pkgver=VERSION/pkgver=${version//-/_}/" "$scripts/PKGBUILD" > "$work/PKGBUILD"
# makepkg records absolute paths and the packaging system's package database.
# Keep personal directories, configuration and the host database out of it.
bwrap --unshare-net --ro-bind /usr /usr --ro-bind /etc /etc --proc /proc --dev /dev \
    --symlink usr/bin bin --symlink usr/lib lib --symlink usr/lib lib64 --tmpfs /tmp \
    --dir /var/lib/pacman/local --dir /build --ro-bind "$system" /build/system \
    --ro-bind "$work/PKGBUILD" /build/PKGBUILD --bind "$work/result" /result \
    --clearenv --setenv PATH /usr/bin --setenv HOME /tmp --setenv PKGDEST /result \
    --setenv SOURCE_DATE_EPOCH "$SOURCE_DATE_EPOCH" --chdir /build \
    makepkg --nodeps --noconfirm
dir="$work/FableSpindle.AppDir"
mv "$system" "$dir"
cp "$scripts"/{AppRun,fablespindle.desktop,fablespindle.svg} "$dir/"
mkdir -p "$dir/usr/lib" "$dir/usr/share/licenses/fablespindle/appimage"
cp -a "$deps/llama"/{libllama.so.1*,libggml.so.1*,libggml-base.so.1*,libmtmd.so.1*,libggml-cpu-x64.so} "$dir/usr/lib/"
cp "$deps/llama/LICENSE" "$dir/usr/share/licenses/fablespindle/llama.cpp.txt"
llama_licenses="$dir/usr/share/licenses/fablespindle/llama.cpp"
mkdir "$llama_licenses"
tar -xzf "$deps/headers.tar.gz" --strip-components=1 -C "$llama_licenses" --wildcards \
    '*/licenses/LICENSE-jsonhpp' '*/vendor/wuffs/LICENSE' '*/vendor/hash/*/LICENSE*'
tar -xOzf "$deps/headers.tar.gz" --wildcards '*/vendor/miniaudio/miniaudio.h' |
    sed -n '/^This software is available as a choice of the following licenses/,$p' > "$llama_licenses/miniaudio.txt"
test -s "$llama_licenses/miniaudio.txt"
cp "$scripts"/notices/*.txt "$deps"/{runtime-source.tar.gz,fuse.tar.xz,squashfuse.tar.gz} "$dir/usr/share/licenses/fablespindle/appimage/"
image="$work/result/FableSpindle-$version-linux-x86_64.AppImage"
(cd "$work" && ARCH=x86_64 ./deps/appimagetool --appimage-extract-and-run --runtime-file deps/runtime --no-appstream FableSpindle.AppDir "result/${image##*/}")
"$image" --appimage-extract-and-run --version | grep -F "$revision"
cp "$deps/inputs.txt" "$scripts/COMPONENTS.md" "$work/result/"
(cd "$work/result" && stat -c '%n %s' ./*.AppImage ./*.pkg.tar.zst >> build.txt &&
    LC_ALL=C sha256sum ./COMPONENTS.md ./*.AppImage ./build.txt ./*.pkg.tar.zst ./inputs.txt > SHA256SUMS && sha256sum -c SHA256SUMS)
mv -T "$work/result" "$out"
echo "$out"

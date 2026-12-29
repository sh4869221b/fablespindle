#!/usr/bin/env bash
# Development/CI validation only. EPUBCheck is not an application dependency.
set -euo pipefail
probe=$(realpath "${1:?storage-probe binary}")
books=$(realpath "${2:?empty scratch directory}")
archive=${3:-"$books/epubcheck.zip"}
java=${JAVA:-java}
version=5.4.0
digest=33350c61038e71dfb3d45a76aed04bf5481e6d5500cb780f6e98db8bbd15a28c

if [[ $# -lt 3 ]]; then
    curl --fail --location --proto '=https' --output "$archive" \
        "https://github.com/w3c/epubcheck/releases/download/v$version/epubcheck-$version.zip"
fi
printf '%s  %s\n' "$digest" "$archive" | sha256sum --check
unzip -q "$archive" -d "$books"
checker="$books/epubcheck-$version/epubcheck.jar"
test "$("$java" -jar "$checker" --version)" = "EPUBCheck v$version"
echo "EPUBCheck v$version (warnings are validation failures)"

"$probe" epub-check "$books" "$java" "$checker"

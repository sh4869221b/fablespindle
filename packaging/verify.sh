#!/usr/bin/env bash
# Verify a candidate offline. The trusted release key must come from outside it.
set -euo pipefail
if (( $# != 4 )); then
    echo "usage: $0 DIRECTORY VERSION COMMIT TRUSTED-KEYRING.gpg" >&2
    exit 2
fi
version=$2
revision=$3
keyring=$(realpath -e -- "$4")
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+(-[a-z0-9.]+)?$ && $revision =~ ^[0-9a-f]{40}$ ]]
cd "$1"
gpgv --keyring "$keyring" release.txt.asc release.txt
# The maintainer signs the result for the frozen file set, not a mutable URL.
head -n 1 release.txt | grep -Fx "FableSpindle $version $revision linux-x86_64"
sed -n '2p' release.txt | cmp - <(sha256sum SHA256SUMS)
image=FableSpindle-$version-linux-x86_64.AppImage
pkg=fablespindle-${version//-/_}-1-x86_64.pkg.tar.zst
sha256sum ./COMPONENTS.md "./$image" ./build.txt "./$pkg" ./inputs.txt | cmp - SHA256SUMS
head -n 1 build.txt | cmp - <(head -n 1 release.txt)
stat -c '%n %s' "./$image" "./$pkg" | cmp - <(tail -n 2 build.txt)
for check in components install update removal recovery offline epub ime speech cpu amd image search; do
    [[ $(grep -c "^$check " release.txt) == 1 ]]
    grep -Eq "^$check PASS [^[:space:]]" release.txt || { echo "Missing approval: $check" >&2; exit 1; }
done
echo "Release verification passed."

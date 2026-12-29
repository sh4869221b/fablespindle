#!/usr/bin/env bash
# Manual release preparation only. No repository writes, publication or signing.
set -euo pipefail
if (( $# < 2 || $# > 3 )); then
    echo "usage: $0 VERSION COMMIT [INPUT-DIRECTORY]" >&2
    exit 2
fi
cd "$(git rev-parse --show-toplevel)"
version=$1
revision=$2
repo=sh4869221b/fablespindle
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+(-[a-z0-9.]+)?$ ]]
[[ $(git rev-parse HEAD) == "$revision" ]]
git diff --exit-code HEAD -- app packages probes packaging docs .github workspace.blood package.lock LICENSE README.md
git show HEAD:app/launch.blood | grep -Fx "priv const VERSION:str = \"$version\""
[[ $(gh api "repos/$repo/commits/main" --jq .sha) == "$revision" ]] || { echo "Not current main" >&2; exit 1; }
run=$(gh run list -R "$repo" --branch main --event push --workflow linux.yml --commit "$revision" --limit 1 --json conclusion,headSha,url --jq '.[0] | select(.conclusion == "success") | [.headSha,.url] | @tsv')
[[ $run == "$revision"$'\t'https://github.com/"$repo"/actions/runs/* ]] || { echo "No successful Linux CI for this commit" >&2; exit 1; }
tags=$(gh api "repos/$repo/git/matching-refs/tags/v$version" --jq '.[].ref')
if grep -Fxq "refs/tags/v$version" <<< "$tags"; then echo "Version already tagged" >&2; exit 1; fi
packaging/package.sh "${@:3}"
cd ".blood/dist/$revision"
{
    head -n 1 build.txt
    sha256sum SHA256SUMS
    echo "CI ${run#*$'\t'}"
    for check in components install update removal recovery offline epub ime speech cpu amd image search; do
        echo "$check PENDING"
    done
} > release.txt
echo "Not approved. Record results for these files in release.txt before signing."

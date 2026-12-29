#!/usr/bin/env bash
# Build the committed sources, including their revision, without editing the checkout.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
revision=$(git rev-parse HEAD)
output="$PWD/.blood/fablespindle"
mkdir -p .blood
source_dir=$(mktemp -d)
trap 'rm -rf -- "$source_dir"' EXIT
git archive "$revision" workspace.blood package.lock app packages probes | tar -x -C "$source_dir"
cd "$source_dir"
sed -i "s/source (commit unknown)/$revision/" app/launch.blood
blood pkg fetch
blood --frozen build app.main --release -o "$output"
"$output" --version

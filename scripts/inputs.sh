#!/usr/bin/env bash
# Only use the authenticated public tools, Atlas source and Connect fixtures.
set -euo pipefail
work=$(realpath "$1")
kit=$(jq -er .kit release.json)
daemon=$(jq -er .daemon release.json)
for version in "$kit" "$daemon"; do
  [[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
done
archive="orqella-shell-kit-$kit.tar.gz"
binary="orqella-$daemon-linux-x86_64.tar.gz"
mkdir "$work/downloads"
gh release download "shell-kit-v$kit" --repo orqella/orqella --dir "$work/downloads" \
  -p "$archive" -p "$archive.sha256" -p "$archive.sha256.minisig"
gh release download "v$daemon" --repo orqella/orqella --dir "$work/downloads" \
  -p "$binary" -p ORQELLA_UPDATE.json -p ORQELLA_UPDATE.json.minisig
bash scripts/verify-inputs.sh "$work"

# Export committed files only. Never use the repository's embedded UI,
# implementation, build output or private module/client checkouts.
git init --quiet --bare "$work/core.git"
git -C "$work/core.git" remote add origin https://github.com/orqella/orqella.git
export_tree() {
  local dir=$1 commit=$2 path=$3
  [[ $commit =~ ^[0-9a-f]{40}$ ]]
  git -C "$work/core.git" fetch --quiet --depth=1 --no-tags --filter=blob:none origin "$commit"
  test "$(git -C "$work/core.git" rev-parse FETCH_HEAD)" = "$commit"
  mkdir -p "$work/$dir"
  git -C "$work/core.git" archive "$commit:$path" | tar -xf - -C "$work/$dir"
}
export_tree source/examples/atlas "$(jq -er .source release.json)" examples/atlas
export_tree site "$(jq -er .connect_fixture release.json)" tests/fixtures/connect-v1
jq -er .connect release.json | cmp - "$work/site/SOURCE"
(cd "$work/site" && sha256sum --strict -c SHA256SUMS)

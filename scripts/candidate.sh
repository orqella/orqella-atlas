#!/usr/bin/env bash
set -euo pipefail
work=$(realpath "$1")
kit=$work/kit
src=$work/source/examples/atlas
version=$(jq -er .version release.json)
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
test "$(jq -er .version "$src/shell.json")" = "$(jq -er .source_version release.json)"
export ORQELLA="$work/orqella" ORQELLA_CONNECT_SITE="$work/site" ORQELLA_HOME="$work/home"
sh "$src/build.sh" "$kit" "$work/build"
# The signed product can advance without rewriting a published Kit example.
jq --arg version "$version" '.version = $version' "$src/shell.json" > "$work/build/shell.json"
profiles=$(jq -er '.product.profiles | join(",")' "$src/shell.json")
node "$kit/conformance/run.mjs" "$ORQELLA" "$work/build" "$profiles" \
  "$src/navigation.json" > "$work/browser.json"
jq -e 'select(.status == "passed" and .unassessed == []) | .connect_report' \
  "$work/browser.json" > "$work/report.json"
test ! -e dist
"$ORQELLA" shell pack "$work/build" --connect-report "$work/report.json" --output dist >/dev/null
bash scripts/verify.sh "shell-v$version" dist candidate
archive="$PWD/dist/orqella-shell-$version.tar.gz"
"$ORQELLA" shell verify "$archive" >/dev/null
mkdir "$work/static"
tar -xzf "$archive" -C "$work/static" --no-same-owner
node "$kit/conformance/boundaries.mjs" product "$work/static/web"
sh "$src/check.sh" "$kit" "$archive" > "$work/runs.jsonl"
node "$kit/conformance/matrix.mjs" "$ORQELLA" "$archive" "$work/runs.jsonl" > matrix.json
jq -se '
  (map(.client) | sort) == ["android","browser","desktop","ios"] and
  all(.[]; .status == "passed" and
    (if .client == "browser" then .unassessed == []
     else .unassessed == ["connect-shared-origin"] end))
' "$work/runs.jsonl" >/dev/null
jq -e '.connectEvidenceInArchive and all(.runs[]; .status == "passed")' matrix.json >/dev/null
bash scripts/verify.sh "shell-v$version" dist candidate

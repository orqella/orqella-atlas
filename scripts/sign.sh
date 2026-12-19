#!/usr/bin/env bash
# Only the protected signing step receives these secrets.
set -euo pipefail
umask 077
secret=${ATLAS_MINISIGN_KEY_B64:?missing Atlas signing key}
password=${ATLAS_MINISIGN_PASSWORD:-}
unset ATLAS_MINISIGN_KEY_B64 ATLAS_MINISIGN_PASSWORD
test -s atlas.pub
bash scripts/verify.sh "$1" dist candidate
key=$(mktemp)
trap 'rm -f "$key"' EXIT
printf '%s' "$secret" | base64 -d > "$key"
unset secret
printf '%s\n' "$password" | setsid --wait minisign -S -s "$key" \
  -m dist/ORQELLA_SHELL_V2.json -x dist/ORQELLA_SHELL_V2.json.minisig -t "version:${1#shell-v}"
unset password
bash scripts/verify.sh "$1" dist signed

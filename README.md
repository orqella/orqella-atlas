# Atlas: an example dashboard for testing Orqella

Atlas is a working alternative to Orqella’s default dashboard. We use it to
test whether you can switch dashboards, open modules on another machine,
and switch back without losing your workspace. We test the same Atlas build
in a browser, through Connect, and with simulated Desktop, Android and iOS clients.

If you’re building your own dashboard, Atlas shows how to use the public
Shell Kit without depending on the official dashboard’s source code.
You don’t need Atlas for everyday use of Orqella.

## About this repository

`orqella/orqella-atlas` distributes signed releases of `io.orqella.examples.atlas`.
The [source](https://github.com/orqella/orqella/tree/f572996ae2e38f3352c33a877799e6f39601aaa8/examples/atlas)
lives in core. This repository holds [release pins](release.json), verification and automation.
Atlas has its own signing identity and update channel.

## Install a published release

Use Orqella 0.26.0 or later and approve the new SLH-DSA publisher.
For module instances, use Core 0.27.0 or later on each participating machine.
Use matching hubs for multi-machine
**Sync**. Choose **Use local modules** to apply a local template instead.
Atlas uses HTTP 1.1 and client adapter 1. Save
[`atlas.pub`](atlas.pub) from the reviewed release tag. Confirm the SHA-256
fingerprint with the publisher through a trusted channel before using it.
The official update key in this repository verifies build tools only.
It cannot authenticate Atlas.

On the serving hub, verify the key file and request a review of the signed
release. The publisher command expects the second line of `atlas.pub`,
not the fingerprint.

```sh
set -e
printf '%s  atlas.pub\n' db42cf88411b7f93f1814c7c41181adcbdcd3612513e6fbf2d0088b1872f0557 | sha256sum -c -
key=$(sed -n '2p' atlas.pub)
orqella shell publisher io.orqella.examples.atlas orqella/orqella-atlas "$key"
```

Review the publisher, source, version and Connect claim. A dashboard has
full access to the current dashboard session. To install, repeat the command
with `--approve DIGEST` using the digest from that review. In **Shells and
recovery**, try **Use once** before saving a preference. The hub default,
module permissions and automatic updates are separate decisions. For Fleet,
choose **Open official UI once**. If Atlas cannot start, visit
`/__orqella/recovery` on the hub or use **Ctrl/⌘+Shift+.**.

## Verify a candidate

Use a fresh Linux x86-64 checkout with Git, GitHub CLI, GNU tar, jq, Minisign 2,
Node 22 and Chromium via the Playwright version in `release.json`. Set
`PLAYWRIGHT_MODULE` to the absolute path to `playwright/index.mjs`. Use an
empty working directory for downloaded inputs and a clean checkout without
`dist/`. The build needs no signing credentials.

```sh
set -eu
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
bash scripts/inputs.sh "$work"
bash scripts/candidate.sh "$work"
bash tests/release.sh
```

The input step downloads the exact public daemon and kit versions. It checks
the signed daemon inventory, the signed kit checksum and the reviewed kit
hash **before** extracting either. It exports only the pinned Atlas project
and `tests/fixtures/connect-v1` from two public core revisions. The fixture
commit (`connect_fixture`) must contain the reviewed website source revision
(`connect`) and pass its checksum list. No website access is required.
The build collects a Connect report, packs it
into the manifest, verifies both reviewed hashes and reruns that single
archive across browser and simulated Desktop, Android and iOS. `matrix.json`
records the results; live Connect and real devices need separate verification.
The release test uses temporary keys and a simulated draft.

For a new version, update the source pin and the source link above together,
independently of the kit pin. `source_version` identifies the upstream
example. The signed product uses `version`, which can advance independently
when repackaging the same source. Only the generated manifest's version
changes before Connect and client testing.
Review both hashes from a fresh build with the public kit's Atlas instructions
before committing `release.json`. Check the matrix and native device evidence.
Manual workflow runs and pull requests only check candidates.

## Protected release

1. Commit the reviewed **public** `atlas.pub` in minisign format. A move to
   SLH-DSA requires verifier-capable clients and separate approval of the
   new Atlas publisher. Preserve `.minisig` asset names for discovery. Restrict
   the GitHub `atlas-signing` environment to `shell-v*` tags. Keep
   `ATLAS_MINISIGN_KEY_B64` (base64
   of the dedicated Atlas private key file) and `ATLAS_MINISIGN_PASSWORD`
   (if encrypted) in that environment only. Never reuse the official key.
2. Run the read-only candidate workflow and inspect its matrix and archive
   before pushing `shell-vVERSION` at the reviewed commit. The tag triggers
   a fresh candidate check, then automatic signing with no deployment review.
   Only the signing step receives the secrets.
3. The publisher checks the remote tag, creates one draft and verifies the
   four downloaded assets, signature, inventory and tag before promotion.
   A failed draft stays private. Investigate before retrying; the workflow
   refuses to replace an existing release or reuse a draft. Publish corrections
   under a new version.
4. After publication, download the four assets into an empty directory and
   run `bash scripts/verify.sh shell-v0.1.7 DIRECTORY signed` from the matching
   checkout. Repeat the install and recovery checks on a disposable hub.

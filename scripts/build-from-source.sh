#!/usr/bin/env bash
# Build the zengram-lite bundle FROM SOURCE into demo/.
#
# The browser bundle (zengram_wasm_bg.wasm + wasm-bindgen JS glue) links the
# Zeta engine + the Zengram memory tier, whose Rust source lives in the closed
# monorepo (github.com/genezhang/zeta) — NOT in this repository. This script is
# for maintainers / NDA holders with engine-source access; ordinary users get the
# published bundle via `scripts/fetch-artifact.sh` (see README).
#
# The glue crate `zengram-wasm` lives in the monorepo at crates/zengram-wasm
# (it must, because it links the full engine); this script drives its release
# build and drops the web + nodejs bundles into demo/.
#
# Usage:
#   ZETA_REPO=/path/to/zeta ./scripts/build-from-source.sh
#
# Requires: the monorepo checkout, rustup wasm32-unknown-unknown target, and a
# wasm-bindgen CLI whose version matches the monorepo's Cargo.lock (0.2.x).
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
dest="$(cd "$here/.." && pwd)/demo"

repo="${ZETA_REPO:-}"
if [[ -z "$repo" || ! -d "$repo/crates/zengram-wasm" ]]; then
  echo "!! Set ZETA_REPO to a checkout of the closed Zeta monorepo." >&2
  echo "   e.g. ZETA_REPO=/home/you/zeta $0" >&2
  exit 1
fi

# The monorepo's own packaging script, so that this is the build that ships, with its
# license files. It stops when the third-party notices are out of date.
crate="$repo/crates/zengram-wasm"
bash "$crate/npm/build-npm.sh"

rm -rf "$dest/pkg-web" "$dest/pkg"; mkdir -p "$dest/pkg-web" "$dest/pkg"
cp -r "$crate/npm/pkg-web/." "$dest/pkg-web/"    # browser demo
cp -r "$crate/npm/pkg-node/." "$dest/pkg/"       # smoke tests

# Node module-type markers for the generated bundles: the nodejs target is
# CommonJS, the web target is an ES module. The repo root's package.json is
# type:module, so without these the CJS nodejs bundle (demo/pkg/) would be
# misread as ESM by Node and the smoke tests' named imports would fail.
printf '{\n  "type": "commonjs"\n}\n' > "$dest/pkg/package.json"
printf '{\n  "type": "module"\n}\n' > "$dest/pkg-web/package.json"

echo "==> done. Serve demo over HTTP (python3 -m http.server -d demo 8080), or:"
echo "    node demo/smoke.mjs"

#!/usr/bin/env bash
# Native tests of the pure game package, plus type-checks of both packages for wasm.
set -euo pipefail
cd "$(dirname "$0")/.."
odin test odin/game -collection:yc=odin -o:speed -define:ODIN_TEST_THREADS=1 -vet-shadowing -vet-unused
odin check odin/game -collection:yc=odin -target:js_wasm32 -no-entry-point -vet-shadowing -vet-unused
odin check odin/platform/web -collection:yc=odin -target:js_wasm32 -vet-shadowing -vet-unused

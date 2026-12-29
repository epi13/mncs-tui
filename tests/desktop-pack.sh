#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
export XDG_STATE_HOME=$tmp/state
export MNCS_VM
MNCS_VM=$(realpath "${MNCS_VM:-../mncs-vm/target/release/mncs-vm}")
bin/mncs-desktop-pack "$tmp/tree"
cd "$tmp/tree/mncs-tui"
[[ -z $(find . -type f -name '*.mncs' -print -quit) ]]
export MNCS_DESKTOP_COMPOSITION=$PWD/artifacts/constrained.vm
printf laiq | bin/mncs-desktop >"$tmp/first"
grep -q 'profile(6).*split 0%' "$tmp/first"
printf 'q' | bin/mncs-desktop >"$tmp/second"
grep -q 'MNCS 6  ws 1/1' "$tmp/second"
printf '2atiq' | bin/mncs-desktop --temporary >"$tmp/tabs"
grep -q 'doc 102' "$tmp/tabs"
echo corrupt >>artifacts/core.vm
if bin/mncs-desktop --temporary </dev/null 2>"$tmp/error"; then exit 1; fi
grep -q 'Damaged desktop package' "$tmp/error"
echo 'PASS offline package, compiled preferences, restart, local tabs and corruption refusal'

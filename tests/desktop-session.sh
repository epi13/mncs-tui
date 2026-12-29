#!/usr/bin/env bash
# Exercise the actual VM transport and file effects under an isolated state root.
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
export XDG_STATE_HOME=$tmp MNCS_DESKTOP_COMPOSITION=$tmp/preferences.mncs
state=$tmp/mncs-tui/desktop-v2.json
run() {
  printf '%s' "$1" | bin/mncs-desktop "${@:2}" >"$tmp/frame"
}
expect() { grep -Fq -- "$1" "$tmp/frame" || { cat "$tmp/frame"; exit 1; }; }
run 2atq
expect 'README.md [desktop_core.mncs]'
[[ $(stat -c %a "$state") == 600 ]]
cp "$state" "$tmp/good"
run 5q
expect 'Preview 5'
cmp "$state" "$tmp/good"
run q
expect 'README.md [desktop_core.mncs]'
run 'wq' --observe
expect 'mncs-ui'
cmp "$state" "$tmp/good"
run 'vq'
expect 'Unavailable in this context'
for sample in compositions/*.mncs; do
  cp "$sample" "$MNCS_DESKTOP_COMPOSITION"
  run 'lacq' --temporary
  expect 'Preview 6'
  expect 'MNCS 6'
done
cp compositions/corner.mncs "$MNCS_DESKTOP_COMPOSITION"
run 'laq'
expect 'MiB used'
run 'uq'
expect 'README.md [desktop_core.mncs]'
printf 'invalid' >"$MNCS_DESKTOP_COMPOSITION"
run 'lq'
expect 'Composition unavailable'
expect 'README.md [desktop_core.mncs]'
printf '{"record":' >"$state"
run 'q'
expect 'Invalid saved state'
expect 'MNCS 1'
run $'\033[<2;4;6Mq' --temporary --pointer
expect '1 minimal'
run '2agtiq' --temporary
expect 'doc 201'
run '3aq' --temporary
expect 'VM pid'
echo 'PASS resident transport, restore, rollback, grouping, menus and providers'
run '2atgiq' --temporary --json
jq -es 'length==6 and all(.[]; .schema_version=="mncs.tui.desktop-frame/1" and .frame.record.name=="Frame") and (map(.artifact)|unique|length)==1' "$tmp/frame" >/dev/null
echo 'PASS machine-readable resident frames'

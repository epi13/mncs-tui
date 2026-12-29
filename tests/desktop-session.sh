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

# No presentation choice or command-line preference manufactures a signer.
(
  unset MNCS_RELATIONS_CONFIG
  export MNCS_DESKTOP_SESSION=ses_test_no_provider MNCS_DESKTOP_CONSUMER=viewer
  run "2avq" --tools --temporary --json
  jq -es 'last | .authority == null and .notice == "Unavailable in this context"' "$tmp/frame" >/dev/null
)
echo "PASS missing signed authority"

# Synthetic registrations and live disappear/reconnect, isolated from the family.
fixture=$tmp/family
mkdir -p "$fixture/mncs-tui/bin" "$fixture/mncs-tui/applications" "$fixture/mncs-tui/.mncs" "$fixture/mncs-broken/.mncs"
cp bin/mncs-desktop "$fixture/mncs-tui/bin/"
mkdir -p "$fixture/mncs-tui/target/devices"
cp target/devices/terminal "$fixture/mncs-tui/target/devices/"
cp applications/desktop_core.mncs "$fixture/mncs-tui/applications/"
cp .mncs/project.json "$fixture/mncs-tui/.mncs/"
printf '{' >"$fixture/mncs-broken/.mncs/project.json"
desk=$fixture/mncs-tui/bin/mncs-desktop
"$desk" --catalog >"$tmp/catalog"
grep -Fxq $'mncs-tui\tterminal-ui' "$tmp/catalog"
register_fixture() {
  mkdir -p "$fixture/$1/.mncs"
  printf '{"repository":"%s","contracts":{"provides":[{"contract":"example"}]}}\n' "$1" >"$fixture/$1/.mncs/project.json"
  echo 'fixture' >"$fixture/$1/README.md"
}
register_fixture mncs-one
coproc TEST_CLIENT { exec "$desk" --json --temporary --contracts=terminal-ui,example,absent,missing; }
client_pid=$TEST_CLIENT_PID
exec 3<&"${TEST_CLIENT[0]}" 4>&"${TEST_CLIENT[1]}"
check_frame() {
  local data
  if [[ -n $1 ]]; then printf '%s' "$1" >&4; fi
  IFS= read -rt 30 data <&3
  jq -e --arg expected "$2" '.capability==$expected' <<<"$data" >/dev/null
}
check_frame '' terminal-ui
check_frame w example
register_fixture mncs-two
check_frame r offline
mv "$fixture/mncs-one/.mncs/project.json" "$tmp/one"
check_frame r offline
mv "$fixture/mncs-two/.mncs/project.json" "$tmp/two"
mv "$tmp/one" "$fixture/mncs-one/.mncs/project.json"
check_frame r example
printf q >&4
wait "$client_pid"
echo 'PASS malformed, ambiguous, substituted and returning registrations'

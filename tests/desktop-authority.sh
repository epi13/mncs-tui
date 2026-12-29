#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
export HOME=$tmp
mkdir -p "$HOME/.config/mncs-terminal-trust"
profile=$HOME/.config/mncs-terminal-trust/desktop.json
for spec in absent expired revision;do
  if [[ $spec != absent ]];then
    jq -n --arg spec "$spec" '{schema:"mncs.managed-desktop/1",session:"ses_test",consumer:"tester",claim:"claim:test",revision:("0"*40),expires:(if $spec=="expired" then 1 else (now|floor)+60 end)}' >"$profile"
  fi
  if bin/mncs-managed-desktop --check >"$tmp/log" 2>&1;then exit 1;fi
  if [[ $spec == revision ]];then grep -q 'checkout changed' "$tmp/log";fi
done
echo 'PASS absent and expired profiles and revision mismatch refused'

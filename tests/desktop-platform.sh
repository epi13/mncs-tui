#!/usr/bin/env bash
# Real PTY delegation, graphical protocol and fail-closed application dispatch.
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
export XDG_STATE_HOME=$tmp
mux=(tmux -L "desktop-test-${tmp##*.}" -f /dev/null)
cleanup() {
  "${mux[@]}" kill-server 2>/dev/null || :
  rm -rf -- "$tmp"
}
trap cleanup EXIT
if bin/mncs-desktop --temporary --tty-fd=5 5<>/dev/null; then exit 1; fi
"${mux[@]}" new-session -d 'exec 5<>/dev/tty; exec bin/mncs-desktop --temporary --tty-fd=5 </dev/null >/dev/null'
"${mux[@]}" send-keys -l 2ai
for _ in {1..100}; do
  "${mux[@]}" capture-pane -p >"$tmp/screen"
  if grep -q 'doc 101' "$tmp/screen"; then break; fi
  sleep .1
done
grep -q 'profile(2).*doc 101' "$tmp/screen"
"${mux[@]}" send-keys q
printf '@792x544\n2aiq' | bin/mncs-desktop --temporary --canvas >"$tmp/frames"
tail -1 "$tmp/frames" | cut -f1 | grep -q '142/14/118/34/50/true'
tail -1 "$tmp/frames" | cut -f2 | base64 -d >"$tmp/body"
grep -q 'profile(2).*doc 101' "$tmp/body"
printf bq | bin/mncs-desktop --temporary --json |
  jq -es 'last | .application.status=="idle" and .authority==null and (.notice|contains("withheld"))' >/dev/null
echo 'PASS delegated PTY, graphical controls, semantic parity and denied application'
printf 'n2byq' | bin/mncs-desktop --temporary --json >"$tmp/apps"
jq -es '.[1].notice=="Selected mncs.tui.launcher" and
  (.[3].notice|contains("previewing")) and .[4].application.status=="idle"' "$tmp/apps" >/dev/null
echo 'PASS application selection and preview isolation'
tail -1 "$tmp/frames" | cut -f4 | grep -q '3/16/398/760/110/'
printf '2amq' | bin/mncs-desktop --temporary --canvas >"$tmp/menu"
tail -1 "$tmp/menu" | cut -f4 | grep -q '3/16/508/760/0/'
echo 'PASS native split and menu overlay geometry'

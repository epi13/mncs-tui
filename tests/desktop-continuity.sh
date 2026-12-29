#!/usr/bin/env bash
# Dedicated sessions only. Never attach to or stop a user's tmux server.
set -euo pipefail
cd "$(dirname "$0")/.."
temp=$(mktemp -d)
export XDG_STATE_HOME=$temp
name=check-${temp##*.}
server=(tmux -L "mncs-desktop-v1-$name")
client=(tmux -L "client-$name" -f /dev/null)
cleanup() {
  "${client[@]}" kill-server 2>/dev/null || :
  "${server[@]}" kill-server 2>/dev/null || :
  rm -rf -- "$temp"
}
trap cleanup EXIT
await_frame() {
  for _ in {1..100}; do
    bin/mncs-desktop --capture="$name" >"$temp/current" || return 1
    if grep -Fq "$1" "$temp/current"; then return; fi
    sleep .1
  done
  cat "$temp/current" >&2
  return 1
}
wait_client() {
  for _ in {1..60}; do
    if [[ $("${server[@]}" list-clients -F '#{client_readonly}') == "$1" ]]; then return; fi
    sleep .1
  done
  return 1
}
bin/mncs-desktop --catalog >"$temp/catalog"
grep -Fxq $'mncs-debug\tdebugger' "$temp/catalog"
bin/mncs-desktop --start="$name" --contracts=terminal-ui,debugger,family-map,public-controller-contract
await_frame 'm menu'
root=$("${server[@]}" display-message -p '#{pane_pid}')
supervisor=$(pgrep -P "$root" -x bash | head -1)
vm=$(pgrep -P "$supervisor" -x terminal)
"${server[@]}" send-keys -l '2awti'
await_frame 'capability debugger'
grep -Fq 'doc 203' "$temp/current"
"${client[@]}" new-session -d -s viewer -x 80 -y 24 "env -u TMUX bin/mncs-desktop --attach=$name --observe"
wait_client 1
"${client[@]}" send-keys -t viewer w
sleep .4
await_frame 'doc 203'
"${server[@]}" detach-client -s "mncs-$name"
wait_client ''
"${client[@]}" new-session -d -s actor -x 80 -y 24 "env -u TMUX bin/mncs-desktop --attach=$name"
wait_client 0
"${client[@]}" send-keys -t actor w
await_frame 'capability family-map'
[[ $vm == "$(pgrep -P "$supervisor" -x terminal)" ]]
"${client[@]}" send-keys -t actor www
await_frame 'doc 203'
"${server[@]}" send-keys q
echo 'PASS independent observation, detach, reattach, activity identity and focus'

#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
export XDG_STATE_HOME=$tmp
mux=(tmux -L "device-${tmp##*.}" -f /dev/null)
cleanup() {
  "${mux[@]}" kill-server 2>/dev/null || :
  rm -rf -- "$tmp"
}
trap cleanup EXIT
for tool in pixels terminal atlas; do test -s "target/devices/$tool"; done
if bin/mncs-desktop --vm-tty=5 --temporary 5<>/dev/null; then exit 1; fi
# Check the linked VM process separately. Keep the shell's own input and output disconnected.
export CHECK_DIR=$tmp
# shellcheck disable=SC2016
"${mux[@]}" new-session -d 'exec 5<>/dev/tty; stty -g <&5 >"$CHECK_DIR/before"; strace -ff -e trace=read,write,ioctl,execve -s 50 -o "$CHECK_DIR/io" bin/mncs-desktop --temporary --vm-tty=5 </dev/null >/dev/null 2>"$CHECK_DIR/err"; stty -g <&5 >"$CHECK_DIR/after"; sleep 2'
await_text() {
  for _ in {1..250}; do
    "${mux[@]}" capture-pane -p >"$tmp/screen" || break
    if grep -Fq "$1" "$tmp/screen"; then return; fi
    sleep .12
  done
  cat "$tmp/err" "$tmp/screen" >&2
  return 1
}
await_text 'm menu'
"${mux[@]}" send-keys -l 2ati
await_text 'doc 102'
"${mux[@]}" resize-window -x 68 -y 18
"${mux[@]}" send-keys -l w
await_text 'mncs-ui'
"${mux[@]}" send-keys -l q
for _ in {1..100}; do [[ ! -s $tmp/after ]] || break; sleep .1; done
cmp "$tmp/before" "$tmp/after"
vm=$(grep -l 'execve(".*devices/terminal"' "$tmp"/io.*)
grep -q '^read(5, "2", 1)' "$vm"
grep -q '^write(5, "MNCS' "$vm"
grep -q '^ioctl(5, TIOCGWINSZ, .*ws_col=68' "$vm"
echo 'PASS same-process VM read, write, resize, interaction and TTY restore'
printf '40 24 1\n0 0 40 24 16777215 0 1 1\nA' | target/devices/pixels target/devices/atlas >"$tmp/test.ppm"
[[ $(wc -c <"$tmp/test.ppm") == 2893 ]]
[[ $(tail -c 2880 "$tmp/test.ppm"|tr -d '\000'|wc -c) -gt 0 ]]
if printf '40 24 1\n0 0 41 24 0 0 1 1\nA' | target/devices/pixels target/devices/atlas >/dev/null; then exit 1; fi
echo 'PASS native pixels, nonempty glyph, clipped frame bounds'
for bad in --app-input=../secret --app-fs=root=.. --app-read=cap=/etc/hosts; do
  if bin/mncs-desktop --temporary --app-bind=test "$bad" </dev/null; then exit 1; fi
done
if bin/mncs-desktop --temporary --app-bind=test --app-records=a --app-fs=a=data </dev/null; then exit 1; fi
printf bq | bin/mncs-desktop --temporary --json --app-bind=mncs.tui.launcher --app-records=extra |
  jq -es 'last | .application.status=="idle" and .authority==null and (.notice|contains("unavailable"))' >/dev/null
echo 'PASS path, duplicate capability and undeclared grant refusal'
if bin/mncs-desktop --rights-tty=5 --tty-fd=6 --temporary; then exit 1; fi
# A real PTY must not be switched to raw mode when authority is absent.
# shellcheck disable=SC2016
"${mux[@]}" new-session -d -s denied 'exec 5<>/dev/tty; stty -g <&5 >"$CHECK_DIR/initial"; if env -u MNCS_RELATIONS_CONFIG timeout 25 bin/mncs-desktop --temporary --rights-tty=5 </dev/null >/dev/null 2>"$CHECK_DIR/denied"; then exit 1; else echo "$?" >"$CHECK_DIR/refusal"; fi; stty -g <&5 >"$CHECK_DIR/restored"; sleep 2'
for _ in {1..260}; do [[ ! -s $tmp/restored ]] || break; sleep .1; done
cmp "$tmp/initial" "$tmp/restored"
test "$(<"$tmp/refusal")" != 124
grep -q 'Error:' "$tmp/denied"
echo 'PASS managed TTY refusal and unchanged termios'
if env -u MNCS_DESKTOP_SESSION bin/mncs-terminal-request 5 >"$tmp/request"; then exit 1; fi
jq -e '.status=="defer" and .grant.descriptor==5 and .grant.operations==["attach","extent","read","write"]' "$tmp/request" >/dev/null
if bin/mncs-terminal-request 7; then exit 1; fi
"${MNCS_VM:-../mncs-vm/target/release/mncs-vm}" compile applications/desktop_core.mncs --output "$tmp/core.vm" >"$tmp/core.json"
for fd in 3 4 5 6; do
  jq -e --arg fd "$fd" --arg artifact "$(jq -r .artifact_id "$tmp/core.json")" '.descriptor==($fd|tonumber) and .schema=="mncs.terminal/1" and .artifact==$artifact' "devices/grants/tty$fd.json" >/dev/null
done
echo 'PASS exact slot manifests and unsigned request refusal'

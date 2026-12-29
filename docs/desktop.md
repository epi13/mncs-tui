# Native desktop v1

One project, four workspaces, eight document slots, no operational grants.
Run in Bash from mncs-tui with sibling mncs-stdlib. Bash samples providers
and reads keys. MNCS decides what to display. Keep the cache outside applications.

```bash
keys=1a
while ((${#keys} <= 1024)); do
  printf %s "$keys" | LINES="$(tput lines 2>/dev/null || echo 20)" \
    mncs-gen10 run-app applications/desktop.json --cache-dir target/desktop-cache -- \
    "$(date +%T)" "$(free -m | awk '/Mem:/{print $3 " MiB used"}')" \
    "$(git status -sb | head -1)" "${diagnostic:-}" \
    "$(head -1 README.md)" "$(head -1 docs/architecture.md)" || break
  read -r -p 'keys (q exits)> ' input || break
  [[ $input == q ]] && break
  keys+=$input
done
```

Enter 1a minimal, 2a development, 3a operations, 4a compact or 5a customized.
Use m for menu and i for inspection. In minimal type dd to open both previews,
t to cycle, x to close the last and w to switch workspace. Enter 5 to preview
lower status with memory, c to cancel or a to apply and u to swap back.
Set diagnostic='fixture failure' before launch for conditional diagnostics.
Empty input refreshes. Save keys to replay with the same ordered providers.
No key runs an external command. Never put secrets in arguments.

Edit profile() using a native override such as
`Profile { ..base, lower:true, monitor:true, failures:true, split:25 }`.
The latest pending choice wins. Counts and split are validated before apply.
The special tab count 9 inherits the profile default until open or close.
Provider identity is positional. Reordering providers changes the replay.
Preview is derived. Input still targets committed state. Undo covers preferences.
Switching to fewer workspaces normalizes the current workspace.

## Verification

```bash
mncs-gen10 test tests/native/desktop.mncs --library applications --library ../mncs-test/native --library ../mncs-stdlib/library --format text
v=../mncs-vm/target/release/mncs-vm
mkdir -p target
"$v" compile applications/desktop_core.mncs --output target/desktop.vm
"$v" admit --artifact target/desktop.vm
"$v" run --artifact target/desktop.vm --callable tui.desktop_core::scenario
```

Six native cases passed locally and on collamore02-windows through Fabric
job mncs-control:c7d1cfaf32d955f99990 (EXECUTED, exit 0). Windows tested
the core only. The VM returned Boolean true in 945 steps without capabilities
for sha256:d797e7f0c34704d1eb884e343bc908e606239ea634099392d0817ad89d9883ce.
Standalone VM compile could not resolve the application import (MNE173).
Gen-10 run-app resolves it.

Captured Fedora frame using repository headings and Git status

```text
MNCS / 2  ws 1                  17:01:45
Docs  2/2  # Architecture
Shell / rows 7  ## desktop/native-1229
1 minimal  2 dev  3 ops  4 small  5 custom
a apply  c cancel  u undo  w workspace  t next  x close last
profile() > workspace > project tabs + shell % 30
argv snapshot / read only / no grants / x drops last view only
[m] menu  [i] inspect
```

GNU time elapsed seconds and peak KiB on Fedora, fixed inputs clock, mem,
shell, empty failure and a,b. Cold minimal 1.62 / 137084. Warm one document
0.55 / 71020, next workspace 0.54 / 71408, dev 0.54 / 71268, next tab
0.53 / 71520, operations 0.55 / 71464, compact 0.55 / 71364 and custom
apply plus undo 0.55 / 71100. These are process peaks, not allocation deltas.
No MNCS process waits between frames. Tests include 256 open/close pairs.
Sustained RSS, subscriptions, Pi and per-object costs remain unqualified.
Frames have 1024 bytes. Provider fields over 64 bytes are rejected.
Control and non-ASCII bytes display as question marks.

## Integration pressures

* Compiler launcher. Run the descriptor repeatedly with its default cache
  under the library root. Ten frames slowed from 2.26 to 2.65 seconds.
  Check library identity against cache changes. Use the external cache above.
* Platform and VM need bounded resident events, resize, provider identities
  and release. Row count is a plan only. Shell output is a snapshot.
  No PTY, mouse, exact positioning, Unicode width, background subscription,
  durable preference store or GUI is implemented.
* Environment and Rights must resolve and recheck operations before dispatch.
  Alpine needs isolated 512 MiB qualification with procfs and the same toolchain.
  No shared image or local Alpine project was changed.
* UI owns reusable nodes, style and accessibility. TUI owns terminal projection.
  Engine can consume future shared plans. Doc and Atlas should index the
  contract when registered. Commons coordinates ownership, Forge verifies
  candidates, Fabric executes tests and Debug supplies evidence.

## Interaction references

[Fluxbox](https://fluxbox.org/), [Blackbox](https://manpages.debian.org/bookworm/blackbox/blackbox.1.en.html)
and [ArchBang](https://archbang.org/faq/) informed the sparse profile.
[Openbox menus](https://openbox.org/help/Menus) suggest on-demand entries.
[i3](https://i3wm.org/docs/userguide.html), [Sway](https://man.archlinux.org/man/sway.5)
and [Awesome](https://awesomewm.org/) informed separating placement from keys.
[tmux](https://github.com/tmux/tmux/wiki/Getting-Started) and
[Screen](https://www.gnu.org/software/screen/manual/screen.pdf#page=49)
distinguish a region from its content. These are design references only.

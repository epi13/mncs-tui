# Resident desktop

From the mncs-tui checkout run `bin/mncs-desktop`. The default Linux
transport needs Bash 5, jq, flock, coreutils, git, awk, sed, procps and the
release mncs-vm in the sibling checkout. Set MNCS_VM to select another
compatible executable. Use a terminal with at least 32 columns for split
content. Standard input also accepts a sequence of keystrokes without a TTY.

## First session

| Input | Result |
| --- | --- |
| 1a | Minimal, four workspaces, clock in the header |
| 2a | Development, automatic tabs and project status |
| 3a | Operations, memory, VM, processes and latest project commit |
| 4a | Compact, one workspace, no clock or shell area |
| 5a | Lower clock and memory, show failures |
| m or secondary click with --pointer | Toggle the contextual menu |
| d, t, x | Open next, cycle, close last view |
| w, g | Next workspace, toggle grouping by project or document role |
| j, k or arrow keys | Scroll the focused document |
| +, - | Adjust shell allocation by five percentage points |
| i, r | Inspect relationships and provider flags, refresh sources |
| l, a, c, u | Load a composition preview, apply, cancel, undo or redo |
| q | Leave the desktop |

Try `1addt` to open two tabs and select the first. Press `5`, inspect the
new status location, then `a` and `u`. A pending choice inhibits effect
requests. The last profile key wins. Closing a view leaves its file alone.
A refresh reacquires provider availability. A missing focus falls back to
the first document, with its identity retained for reconnection.

```bash
printf '2atgiq' | bin/mncs-desktop --temporary
printf '2atgiq' | bin/mncs-desktop --temporary --json
bin/mncs-desktop --observe
```

The JSON mode emits one versioned record per frame, including the artifact
identity, repository, declared capability, notice and typed VM Frame.

The first command runs a disposable session. Observers start from the saved
composition and can navigate independently. Press r to reread the owner's
snapshot. One writer takes a nonblocking lock. Writes replace a private file
atomically in `$XDG_STATE_HOME/mncs-tui` (default ~/.local/state/mncs-tui).
Only committed state is saved. A truncated, incompatible or structurally
invalid record falls back to defaults. No command, host grant, terminal
output or claim is serialized. Undo rotates profile preferences only.

## Install and change a composition

Copy a versioned native source using the ordinary filesystem. For a one-off
selection set MNCS_DESKTOP_COMPOSITION to an absolute file path instead.

```bash
cfg="${XDG_CONFIG_HOME:-$HOME/.config}/mncs-tui"
mkdir -p "$cfg"
install -m 600 compositions/corner.mncs "$cfg/desktop.mncs"
bin/mncs-desktop
```

Press l then a. Edit the installed file and repeat without restarting.
For example, this version keeps the lower monitor and opens documents
automatically with a smaller terminal.

```text
mncs 0.19;
module desktop.preference;
fn compose() -> (result:[u64;7]) {
    let share:u64 = 10 + 10;
    return [1,4,share,1,1,1,1];
}
```

The fields are schema version 1, workspace count 1–4, terminal percentage
0–90, lower status, memory, automatic tabs and failure visibility. The final
four switches must each be 0 or 1. The loader runs an independent bounded
VM call without providers. The resident reducer validates the returned
values. Errors retain the committed profile. To remove the source move it
out of the config directory. Select 1a to revert to built-in defaults.
Version files with your project. No package service is required.

## Live capabilities

The default is a local read-only projection. Use `bin/mncs-desktop --tools`
to expose optional local operations. The adapter checks both the fresh input
and matching VM request. Saved profiles cannot enable these operations.

* o opens the selected file with secure-mode less. s opens a real tmux
  shell in the owning repository. Within tmux it splits below the current
  pane according to the current percentage. Otherwise it starts a session.
  Use normal tmux pane navigation. The shell has your local user privileges.
* f requests a read-only Collamore02 status from the local Fabric controller.
* Set MNCS_DESKTOP_SESSION and MNCS_DESKTOP_CONSUMER to an existing
  Environment session and its consumer. h reads up to eight live claims.
  v executes only the native desktop regression suite on the TUI target
  after a fresh Environment verify allowance. Missing or denied authority
  prevents execution. The result follows its owning project. No arbitrary
  commands, remote jobs or service mutations are accepted by the menu.

The provider table reads four existing repository manifests and at most
eight document references. Registration slots are TUI, UI, Platform and
Engine. Roles are overview, source, manifest and project state. An identity
combines owner and role independently of enumeration order. Providers sample
on demand. The VM owns state transitions, matching, focus, menu availability,
placement and intent. The Linux adapter owns terminal presentation, key
decoding, VM framing, persistence and explicit effects. The VM service uses
stdio with immutable admitted code and no network listener.

## Qualification

Run `tests/desktop-session.sh` with sibling checkouts for transport coverage.
The test isolates state, checks permissions and interruption recovery, and
loads each sample. Native tests are registered as desktop-resident.

```bash
mncs-gen10 test tests/native/desktop.mncs --library applications --library ../mncs-test/native --library ../mncs-stdlib/library --format text
```

15 cases passed on Fedora and on collamore02-windows, Fabric job
mncs-control:616120a91a5a3d76839b, EXECUTED, exit 0. Windows coverage is
the reducer only. Both Fedora and the x86_64 Alpine 3.25.1 musl VM produced
artifact sha256:5b08c6749bab5eeebd5a093331b3cf08fa73a6609c5e826c49413307700304e9.
An isolated offline Alpine container capped at 128 MiB ran the scenario
and served interactive calls from a Fedora adapter. It required the matching
musl libgcc_s.so.1. No shared Alpine instance or project was modified.
This does not qualify a Pi or the full transport on Alpine.

Captured terminal, resized from 90×28 to 55×14, shell allocation 8 to 4 rows

```text
MNCS 2  ws 1/4  mncs-tui                       17:22:13
README.md [desktop_core.mncs]
mncs 0.19;
module tui.desktop_core;
```

Live observations included a successful native verification, active
Environment claims, and Collamore02 FRESH AVAILABLE. An isolated 90×28
tmux test opened a real eight-row shell in the project directory.

| Fedora measurement | Result |
| --- | ---: |
| Compile, admission and first frame | 793 ms |
| Baseline adapter plus VM RSS | 36,388 KiB |
| First and second open, incremental RSS | +40 and 0 KiB |
| First workspace switch, incremental RSS | 0 KiB |
| Load and preview external source | 127 ms |
| Apply | 41 ms |
| After closing both views | 36,464 KiB |
| After 50, 100, 150, 200 further open/close pairs | 36,488 / 36,500 / 36,500 / 36,504 KiB |
| Idle ticks over three seconds, piped transport | 0 |
| Peak cgroup memory including children | 63,737,856 bytes |

Measured with a 128 MiB no-swap systemd user scope and temporary state.
400 interactions averaged 40 ms each. RSS reflects allocator behavior,
not a guaranteed per-view budget. The VM retains its working set.
Interactive input waits wake every 350 ms to deliver deferred resize signals.
No provider refresh runs on those timeouts. No independent subscription
service is used.

Remaining integration work includes dynamic discovery beyond the bounded
provider table, full Unicode cell widths (the adapter strips non-ASCII
provider text), shared live application processes across transports, native
terminal event I/O, exact Rights evidence for privileged service actions,
and a graphical renderer. Shell panes are user-triggered and tmux-owned.
The VM session does not provide interactive host effects. The local adapter
is still required. Do not treat the bounded stability run as a long soak.

---


## Interaction references

[Fluxbox](https://fluxbox.org/), [Blackbox](https://manpages.debian.org/bookworm/blackbox/blackbox.1.en.html)
and [ArchBang](https://archbang.org/faq/) informed the sparse profile.
[Openbox menus](https://openbox.org/help/Menus) suggest on-demand entries.
[i3](https://i3wm.org/docs/userguide.html), [Sway](https://man.archlinux.org/man/sway.5)
and [Awesome](https://awesomewm.org/) informed separating placement from keys.
[tmux](https://github.com/tmux/tmux/wiki/Getting-Started) and
[Screen](https://www.gnu.org/software/screen/manual/screen.pdf#page=49)
distinguish a region from its content. These are design references only.

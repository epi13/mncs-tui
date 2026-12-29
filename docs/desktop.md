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

## Live activities and discovery

```bash
bin/mncs-desktop --catalog
bin/mncs-desktop --start=review --contracts=terminal-ui,debugger,family-map,public-controller-contract
bin/mncs-desktop --attach=review
```

In the attached terminal type `2awti` to inspect the debugger manifest.
Detach with Ctrl-b followed by d. These two commands inspect the same live
activity without taking over its keyboard.

```bash
bin/mncs-desktop --capture=review
bin/mncs-desktop --attach=review --observe
```

Reattach interactively and press w to switch to Atlas. The desktop VM,
focus and any additional panes in the tmux session survive detach. Exit
the desktop with q and close any remaining shells independently.
Use an ordinary terminal outside another tmux client. Named activities
use a separate tmux server per name under the same OS account. Read-only
attachment controls input on that client. It does not isolate mutually
untrusted people sharing one Unix account. Process continuity ends when
the server exits. Saved profiles can still be restored.

The four contract names select workspace providers. Defaults are terminal-ui,
ui-framework, machine-observation and engine-workloads. The catalog reads
sibling mncs-* project registrations, checks directory and declared repository
identity, excludes symlinks and never executes manifest commands. Bounds are
128 manifests, 256 KiB per file and 8 MiB total. At most eight document
references are realized. Generic roles expose README and manifest or project
state. The default TUI and UI providers also expose source. An advertised
contract does not establish runtime health or grant permission.

Press r to rediscover. Missing or ambiguous bindings go offline. A different
repository cannot silently replace a bound owner during an activity. The
original owner can reconnect. Named activities and custom contract sets have
separate state directories. A fresh launch resolves names anew.

## Authority and effects

Use --tools only in an Environment-managed session. Set MNCS_DESKTOP_SESSION
and MNCS_DESKTOP_CONSUMER to the existing session and consumer at launch.
Menu entries are candidate actions. Every optional dispatch requires the
matching native request, fresh input and Environment allowance. In JSON mode
the authority field records the successful decision. A withheld operation
returns a notice and no dispatch.

| Key | Target | Required observation |
| --- | --- | --- |
| o | Selected file in secure-mode less | Environment read |
| f | Collamore02 status from the local Fabric controller | Environment read on mncs-fabric |
| h | Up to eight current claims | Environment read on mncs-environment |
| v | Native desktop suite in mncs-tui | Environment verify and signed Proceed |
| s | Local tmux shell in the owning repository | Environment execute and signed Proceed |

Verification and shell launch require the operator's existing
MNCS_RELATIONS_CONFIG binding. Keep it outside writable projects. The
Environment relational provider checks the authenticated principal, session,
target checkout, revision, action and signed observations. The desktop
requires Proceed, a snapshot, a revision, an exact checkout resource, no
unresolved findings and an observation at most 30 seconds old. Missing
configuration, evidence, timeout and refusal fail closed. No configuration
file or key binding can supply a grant. A shell runs with the OS user's
privileges. Its authorization must cover an interactive session. The
desktop does not mediate commands subsequently entered into that shell.

## Terminal boundary

The admitted core interprets raw key packets and SGR mouse events and emits
alternate-screen, cursor, pointer, repaint and status placement sequences.
It clips provider text, removes terminal controls and handles common wide
and combining characters. Frames carry up to 1,024 scalars and 160 columns.
Input packets carry at most 24 scalars. This is not full grapheme shaping.
Bash still transfers bytes through file descriptors, collects bounded lines,
reads dimensions and handles signals. jq frames the resident VM protocol.
The current VM serve contract exposes no direct TTY descriptor operations.
The service has no network listener. The input timeout handles resize events
without polling providers. The shell adapter presents labels and executes
the small fixed set of authorized effects.

## Qualification

```bash
mncs-gen10 test tests/native/desktop.mncs --library applications --library ../mncs-test/native --library ../mncs-stdlib/library --format text
tests/desktop-session.sh
tests/desktop-continuity.sh
```

The last test needs tmux, procps, Debug and Atlas. It creates dedicated
temporary sessions. The transport suite checks malformed, ambiguous,
substituted and returning provider fixtures and private state recovery.

* Fedora and collamore02-windows passed 20 native cases. Fabric job
  mncs-control:2939f179ae9862dd0930 reported EXECUTED and exit 0. Windows
  coverage is the native core only.
* Fedora and x86_64 Alpine 3.25.1 musl produced the same VM artifact
  sha256:bbc239e2b5d573b4cecaa572b6f133fdbc2f7f6a79f6670267ae7d002ca46a23.
  An isolated network-disabled Alpine container with 128 MiB and the
  matching musl libgcc_s.so.1 served the debugger workspace to a Fedora
  adapter. No shared Alpine instance or Pi was used.
* The live catalog returned 135 contract registrations. In a real named
  activity a read-only client could not switch projects. The next interactive
  client switched from Debug to Atlas while VM PID 2398494 remained unchanged.
* Real Environment read decisions returned live Fabric availability and
  claims. No operational signing configuration was available for live
  verification or shell execution. An isolated temporary Git checkout,
  authenticated test session and the existing Environment two-replica
  signed fixture authorized the actual native suite. The next signed
  generation revoked the right and the desktop withheld execution.
  No test signer was installed in the user's Environment.

Captured terminal after selecting a discovered contract

```text
MNCS 2  ws 2/4  mncs-debug                                              17:43:59
README.md [project.json]
profile(2) > ws 2 > group 0 > doc 203 | split 30%
owner mncs-debug | capability debugger | sources 201,203,0,0,0,0,0,0
```

| Fedora measurement | Result |
| --- | ---: |
| Startup and first frame | 1.88 s |
| Baseline VM, supervisor, codec and adapter RSS | 45,912 KiB |
| First and second document RSS increments | 180 and 68 KiB |
| First workspace change | 74 ms, 0 KiB increase |
| Load, preview and apply | 236 ms plus 126 ms |
| After closing both documents | 46,164 KiB |
| After 50, 100, 150 and 200 further open/close pairs | 46,164 KiB each |
| Average across 400 interactions | 87 ms |
| CPU ticks during three idle seconds on pipes | 0 |
| Peak memory of 128 MiB no-swap scope | 91,181,056 bytes |

These are bounded Fedora observations from a temporary session. The allocator
retained memory after closure. This is not a long soak or a hardware budget
for a Raspberry Pi. Input waits on an interactive TTY wake every 350 ms to
deliver deferred resize signals. There is no independent background subscription
service. Native FD effects, unrestricted application discovery, general
service mutation, graphical rendering and Pi qualification remain separate
integration work.

## Interaction references

[Fluxbox](https://fluxbox.org/), [Blackbox](https://manpages.debian.org/bookworm/blackbox/blackbox.1.en.html)
and [ArchBang](https://archbang.org/faq/) informed the sparse profile.
[Openbox menus](https://openbox.org/help/Menus) suggest on-demand entries.
[i3](https://i3wm.org/docs/userguide.html), [Sway](https://man.archlinux.org/man/sway.5)
and [Awesome](https://awesomewm.org/) informed separating placement from keys.
[tmux](https://github.com/tmux/tmux/wiki/Getting-Started) and
[Screen](https://www.gnu.org/software/screen/manual/screen.pdf#page=49)
distinguish a region from its content. These are design references only.

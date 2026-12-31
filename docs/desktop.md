# Resident desktop

Run `bin/mncs-build-devices` in the checkout, then `bin/mncs-desktop`.
The graphics build reads the native Linux device module from commit
`ee78e324301c116e570fd6c53d67ddb2e1ce3454` in the sibling `mncs-platform`
Git repository. It embeds the module for frame validation, SDL event routing,
resize decisions and hit testing. The packaged desktop runs offline.
An extracted package is ready to run. Linux needs Bash 5, jq, flock,
coreutils, git, awk, sed and procps. Use a terminal with at least 32 columns for split
content. Standard input also accepts a sequence of keystrokes without a TTY.

## Native execution

The Gen-10 C11 backend compiles twelve desktop entries into one resident
process. The linked descriptor policy comes from mncs-vm f707b08.
Rust encodes typed requests and performs Linux I/O. The normal session
and direct terminal share the same compiled functions. No interpreter
or compatibility VM library is shipped. Earlier measurements below
describe the builds identified in their respective sections.

Build with the sibling compiler tools and authenticated Gen-10 stage 3,
a C compiler, Rust with cached libc 0.2.192 and serde_json 1.0.157, Python with Pillow, fontconfig and SDL2 headers.
The native build checks the fixed-point receipt, pinned compiler digest, requested callable and C11 lowering directly. It produces no VM admission receipt. Evaluating a new
MNCS preference also requires bubblewrap on the build host. The
package carries seven values per profile and validates proposals in
the native reducer. The source digest binds the desktop identity.
It does not authenticate a binary. Reissue any managed grants through
the operator for this identity. Never migrate an old signature.

A provisioned, isolated Rights domain starts with no application grants.
It requires an operator-maintained signed snapshot and fresh evidence.
A missing or expired proof cannot authorize a managed terminal.
The ordinary local session does not claim production authorization.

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
In the portable path Bash transfers bytes through file descriptors, collects bounded lines,
reads dimensions and handles signals. jq frames the resident VM protocol.
The stock VM serve executable exposes no direct TTY operation. The linked Linux device below supplies it.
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
service mutation and bootable Pi image packaging remain separate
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
## Linux devices and native applications

From the TUI checkout, build once and start one of the following. The --vm-tty example
gives the desktop an already-open duplex terminal. It works even with no
standard input or standard output connected to that device.

```bash
bin/mncs-build-devices
bin/mncs-desktop --graphics
bin/mncs-desktop --vm-tty=5 5<>/dev/tty </dev/null >/dev/null
bin/mncs-desktop --tty-fd=5 5<>/dev/tty </dev/null >/dev/null
bin/mncs-desktop --tools --application=launcher
```

The native policy checks a delegated terminal slot (3 through 6) after the provider
checks TTY identity and duplex access. Slots 7 through 9 are private.
In --vm-tty the native process reads and writes the selected handle,
queries dimensions, and restores the TTY. In --tty-fd the Bash adapter
transfers bytes. Both use the admitted packet decoder and terminal controls. The graphical client uses SDL2 on a display
with a supported video driver. Its canvas receives VM control rectangles, highlight
state and bindings plus clipped text. Click Development, Apply and Inspect.
Right-click for the contextual menu, scroll with the wheel or use the same
keys as the terminal. The two clients restore the same committed state.
Only one writer can hold a given store. Use --temporary for an independent
preview. The canvas is a workstation projection, not a window compositor.

On each event the adapter looks for applications/NAME.json in the selected
provider. Profile 0.19 descriptors can request LINES. The default admits
only applications with no capabilities. The explicit binding options below
support applications with data effects.
The default launcher receives the contract name as its sole argument.
Press b to request execution, switch workspaces with w and press e to
inspect the original activity's output. Press p to cancel the desktop's
own outstanding job. Refresh with r to poll completion. No background
polling is needed. Closing the writer stops its child. Detaching from the
named session keeps the writer alive. Each of four provider slots retains one job or result. Press n to cycle
compatible applications in the focused repository (at most 64 descriptor
candidates). Press y to select the next occupied job independently of
workspace focus. A launch replaces only its own completed slot. The
desktop refuses launches during configuration preview. Unbound execution uses a 100000 step budget, a
120 second timeout and a bounded local output file. The application label,
origin document and status also accompany machine frames.

The b action requires --tools, a live Environment session, a matching
consumer and signed relations for execute on the absolute descriptor with
a matching worktree claim selected by MNCS_DESKTOP_CLAIM. For multiple
providers set MNCS_DESKTOP_CLAIMS to a JSON object mapping absolute
descriptor paths to live claim IDs. A missing entry fails closed.
Discovery conveys no grant. Use a trusted checkout and compiler. The
plain launcher does not sandbox the compiler. Neither route defends
against concurrent replacement of trusted checkout files.

## Remote VM qualification on 2026-12-28

A Raspberry Pi Zero 2 W Rev 1.0 running 64-bit Debian served the compiled
core using the Alpine ARM64 musl VM under a 128 MiB address space limit.
Fedora provided SSH transport, registration snapshots and terminal
devices. The runtime and compiled artifact were staged privately, checked
with SHA-256 and removed. No source checkout or service was installed.

* VM artifact identity `sha256:864adff6041662dffe9ba1af3f670b8ac3cf52d649f3cbce526099ed55cab2c7`.
* With the TUI registration in an isolated test root, `2ati4aiq` produced
  eight identical JSON frames on Fedora and ARM. Stream SHA-256 was
  `74144022a75ad7ac2c4432f92b64da04ad799f327b886f437ba05f4ac2c170e2`.
* The ARM VM reported 25936 KiB RSS and 31916 KiB high-water RSS after
  two seconds. A second live run through descriptor 5 showed profile 4,
  workspace 1/1 and split 0% after `4ai`. RSS was 25912 KiB.
* These samples cover the VM and remote interaction. A standalone Pi
  image still needs local device, discovery and persistence adapters.
  The graphical display and application runner were tested on Fedora.

Run `tests/desktop-platform.sh` for the local device and projection checks.

The 23 native desktop regressions passed on Fedora and on the authenticated
collamore02-windows Fabric worker. Job `mncs-control:abcfe8d1a6761fde0897`
reported EXECUTED and exit 0. The Windows run covers the native core.
The Linux PTY and graphics adapters require their respective host devices.
The resident session suite also passed in a 128 MiB no-swap Fedora scope.

An isolated temporary Environment checkout used a worktree claim on
applications/launcher.json, an authenticated test participant and signed
test-only Rights observations. The first unmatched effect deferred. The
exact signed effect launched mncs.tui.launcher, returned terminal-ui with
exit 0 after a workspace change and retained its originating provider.
A second launch was cancelled. The next signed generation failed the
right and the desktop withheld execution. These ephemeral test keys grant
no access to a normal checkout.

## Standalone operation

Run `bin/mncs-desktop-pack /tmp/desktop-tree` with a new destination.
This creates a source-free application tree with the admitted core,
five compiled preference expressions, local registration, guide and
device adapters. On a
Linux workstation with the dependencies listed above, use

```bash
cd /tmp/desktop-tree/mncs-tui
MNCS_DESKTOP_COMPOSITION="$PWD/artifacts/constrained.profile" bin/mncs-desktop
```

Press l then a. The same procedure accepts development, minimal, operations
and corner artifacts. SHA256SUMS detects damaged files and the startup handshake
checks artifact identity. Use a trusted transfer channel. Checksums do not
authenticate a publisher. The package starts without a source checkout,
Environment, a model, network or compiler. The two local tabs are the
guide and the packaged contract. External repositories remain offline
until present. Optional application execution still needs the registered
application sources, Gen-10 runner and signed live authority.

The supplied ARM64 Debian 12 archive also carries Debian jq and its shared libraries. Extract it under a user-writable
directory and run `./start` inside the extracted folder. Use
`PROFILE=development ./start` then l and a to change the preference.
The state directory resides beside start. Use --temporary for an isolated
preview. No root access or service installation is required.

## Native composition and device evidence

The native scene function returns five ordered layers with content slots,
bounds, ink and paper. The terminal region follows the same split as the
text projection. The menu takes the full document region while visible.
The original Tk raster path remains available via --tk-graphics. The terminal area in this
graphical projection shows repository status, not a shell emulator.
Native terminal_descriptor delegates a duplex device. Linux still owns
read, write and resize system calls. Environment pressure
`prs_d8116e7cae424b50` records the unresolved fd_read probe (MNE131),
required stream capability and removal test for this adapter.

On 2026-12-28 the physical Zero 2 W ran all session processes locally
under Debian 12 ARM64. A delayed session started after SSH disconnected,
processed 2atiq, selected document 102 and exited 0. A separate on-device
PTY accepted the same keys on duplex descriptor 5 with stdin and stdout
redirected. The compiled constrained preference survived restart. Under a
128 MiB per-process virtual address limit a four-frame 24aq run including
startup took 19.447 seconds before resident JSON codecs and 5.351 seconds
after. Single runs depend on load. The limit does not measure aggregate
system memory.

The VM artifact identity is
`sha256:85f0fc8479774bc9bb6cc93eaaf0bc72ed4bde0d5c5cf0a6b0628a1465434ade`.
All 25 native tests passed on Fedora and collamore02-windows (EXECUTED,
exit 0, receipt `bb1915108c188da265acd0ed52d3c14fdb936cd6fa2f25dca9364b5af27dc19a`).
Run tests/desktop-pack.sh, tests/desktop-platform.sh, tests/desktop-session.sh
and tests/desktop-continuity.sh for the Linux checks. A temporary signed
two-checkout fixture launched the TUI and Debug descriptors, cycled the
job selection, received terminal-ui and debugger with exit 0, then refused
the next launch on revoked evidence. The fixture does not authorize other
checkouts. The graphical pointer run reached Debug document 201.

## Linked terminal and native pixels on Fedora

Build with `bin/mncs-build-devices` from the checkout or choose just
`--terminal` or `--pixels`. The installed build uses the adjacent VM
release library (SHA-256
`d5bc04a105d36f060cde41534f96e5c4bf74f7597d67e12d7a81c54579876e43`),
its matching Rust metadata and thin LTO. The exact dependency names in
the build script belong to that release. A clean source-only checkout
does not supply these archived build products. Use a matching prebuilt
device package or rebuild against a compatible release. The stock VM
checkout and compiler source are unchanged.

The terminal adapter embeds the existing VM library and calls Session
on one admitted artifact for descriptor admission, input, layout and
paint. It performs Linux read, write, poll, ioctl and termios operations
inside that process. The host session protocol still transports provider
data to the desktop. Shell-specific interactive pager and split commands
need the portable TTY path. This integration does not add fd_read as a
general language builtin or change the VM effect log. Environment pressure
prs_d8116e7cae424b50 remains applicable to that interface.

For graphics the Gen-10 compiler emits and admits the raster kernel.
The existing C11 backend lowers it to an arena-free native entry.
The device build imports a local monospace font with fontconfig and
Pillow. MNCS maps coordinates to cells, clips samples and blends RGB
from 2-bit coverage. The SDL2 adapter writes samples directly into the RGB
surface. Only --tk-graphics uses Tk. The renderer
accepts up to 4096 by 2160 pixels, 32 regions, 128 columns and 32 rows
per text region. Non-ASCII glyphs in this atlas render as question marks.
The portable text path retains Unicode handling.

To package matching local binaries use
`bin/mncs-desktop-pack --with-devices NEW_DIRECTORY`. This adds the
compiled session and built devices to the checksum list. Run bin/mncs-desktop
inside the packaged mncs-tui directory. The Linux binaries are specific
to the build host architecture. The earlier ARM64 package retains its
portable device interface.

## Scoped data applications

The provider declares capability names. The operator supplies a matching
identity and exact set of bindings. For example, with an authenticated
session, signed relations and the claim on the Service plan descriptor,
run this from mncs-tui and press b, then e after completion.

```bash
bin/mncs-desktop --tools --temporary \
  --contracts=resident-query-service,terminal-ui,debugger,family-map \
  --application=plan --app-bind=mncs-service.plan \
  --app-records=records --app-input=tests/suite.json \
  --app-arg=all --app-arg=both --app-arg=plan.json --app-output=plan.json
```

Use --app-records=NAME for structured data, --app-read=NAME=FILE for
a read grant and --app-fs=NAME=DIR for a directory inside the private
workspace. Add files inside that directory with --app-input=DIR/FILE.
Directory grants never mount the entire checkout. Inputs, including any
additional local module files, are checked for read authority one at a
time and mounted read-only. The operator selects up to 16 inputs of 2 MiB
each, 8 distinct capabilities and 32 arguments. Paths must stay inside
the selected provider. Duplicate names, mismatched identities, missing
claims and mismatched capability sets fail closed. Process grants,
network access and unrestricted environment passthrough are unavailable.

Bound jobs require Linux bubblewrap, use a cleared environment with LINES,
an isolated PID and network namespace, a private writable job directory,
the compiler, system libraries, standard library and selected sources.
Execution is limited to 120 million steps and defaults to 120 seconds.
Use --app-timeout=SECONDS for a bound job (1 through 300). The visible
result is a bounded preview and, for a selected JSON output, its SHA-256.
The result expires on replacement or session exit. The signed decision
covers the descriptor, checkout observation and claim. Runtime arguments
are operator input, not independently signed. A fresh decision is required
for each launch. Revocation does not terminate an already running job.

## Device verification

Run tests/desktop-devices.sh after building. It checks read, write and
TIOCGWINSZ on descriptor 5 in the linked session process with strace,
including a resize to 68 columns, key routing, terminal restoration,
pixel output, bounds and invalid grant rejection. The interactive image
test clicked Development, Apply, Workspace and Inspect and reached Debug
document 201. Fedora and collamore02-windows passed all 27 native cases.
The Windows receipt was
`e4c5a3a05d959d7c0513f9029f6ac0009c4d5996fd318e5adc40810b89c98e05`
with EXECUTED and exit 0. Linux device tests run separately.

In an isolated checkout the real Service planner produced 52 steps with
SHA-256 `40f6aa56e462d184e3de57701ddaf9a136bf3c82e9d25b60f20da25aa182b523`,
identical to a separately executed reference. Test-only signed Environment
evidence allowed execution and a revoked generation denied relaunch.

## Managed descriptor execution

Use a trusted checkout, executable search path and Environment installation.
The operator supplies an absolute MNCS_RELATIONS_CONFIG with independently
provisioned peer-quorum evidence, MNCS_DESKTOP_CONSUMER, MNCS_DESKTOP_SESSION
and MNCS_TERMINAL_CLAIM covering devices/grants/tty5.json for slot 5.
A grant for desktop_core.mncs alone no longer authorizes the terminal.
Run the read-only preflight first. Its output is diagnostic and cannot be
replayed as a credential.

    bin/mncs-terminal-request 5

    bin/mncs-desktop --rights-tty=5 5<>/dev/tty </dev/null >/dev/null

A managed launch requires a fresh signed execute decision targeting the
exact slot manifest in the active checkout. The manifest names the admitted
artifact and the complete duplex operation set. A different artifact, slot,
operation list or aliased target is rejected. This entry requires the checkout, even when
the portable package has a previously admitted artifact. The linked device
checks the subject, resource, revision, snapshot and wall-clock freshness.
Renewal pins the resource and revision. A denial ends the session and restores
terminal settings. The polling interval is 350 ms when idle. Decisions are
cached for at most five seconds and never beyond the 30-second observation
limit. The underlying provider can take up to 15 seconds to respond.
The boot-relative provider needs clock labels from Environment before use.

With MNCS_RELATIONS_CONFIG set, --vm-tty also requires the managed path.
Without it, --vm-tty is a local, explicitly delegated device. The pinned native VM
policy checks each physical operation against the bound slot, device,
allowed operations, remaining lease and transfer size. The signature binds
the slot manifest through the checkout, revision, target and claim scope.
One grant covers the listed operations. It does not sign individual bytes.
Restoring the pre-session mode and fixed leave sequence is unconditional. Use a trusted launcher and codecs. The
transport is not a sandbox for untrusted host code. The VM process closes
its device on exec and the parent drops its copy after starting the pipeline.
Restoration runs even on denial. No private signer material belongs in
desktop state or in an application package.

## Native window and ARM64

Build with SDL2 development headers and the SDL2 runtime (including Fedora
sdl2-compat). Use CPATH for a separately staged include directory. The
Gen-10 raster entry writes directly to the window surface through the
device binding. The transport uses Bash and jq to frame VM regions and
route input. The SDL adapter supports keyboard, pointer, wheel, expose,
resize and close. Run tests/desktop-screen.sh after building to replay
pointer events through software surfaces without a display.

The ARM64 archive includes the native session, jq, graphical device and atlas.
Run ./start --graphics in the extracted mncs-pi directory on a Debian
ARM64 system with SDL2. Use ./start for the portable terminal. Alpine
needs a musl build of the SDL device and SDL2 in the image. Build the C11 session and Rust
adapter against the same musl target. Use ./start --vm-tty=5 5<>/dev/tty with the
portable input and output streams redirected to /dev/null.

On a Pi Zero 2 W the software display replay used four pointer events
and close under a 128 MiB per-process address limit. Five frames took
28.045 seconds including startup. Fedora and Pi surfaces were identical
outside the clock digits. The uninstrumented ARM64 window process reached
9728 KiB RSS on the dummy video driver. This measures only that process.
Physical monitor output and production signing need separate evidence.

## Operator signing and deployment

Personal approval establishes intent. The Rights service also needs a
verifiable participant, session, effect and a revocable observation.
The operator authenticates the principal through Environment and acquires
a claim for the selected slot in the intended checkout. Run the preflight
in that context. A missing session, claim or provider gives a deferred
request. The consumer name alone is not a participant identity.

The operator of the existing Rights service uses its independently trusted
evidence key and pinned peer heads. For the exact authority request, sign
the existing Right and other required relation observations against the
Environment-reported checkout resource, revision, execute action, session
and authenticated principal. Publish the complete successor bundle and
peer reports using the signed-provider protocol in mncs-rights-provenance.
The workspace and desktop must never issue their own trusted approvals.
A new installation needs independent provisioning of those keys and a
verified first head before provider.initialize is run once. Never initialize
over an existing checkpoint or import qualification keys. No key material
is bundled. An observed preflight still requires a new check at attach.

## Historical ARM64 compatibility build

The historical device build read the canonical descriptor source from the adjacent
VM Git object f707b0853752e66c3020973c591611eb79584f71. Gen-10 emits
the embedded C11 gate, linked with the device on both CPUs. A fresh clone
must include this object. The session ABI uses the existing compatibility
library. For ARM64 the build used its frozen pre-conversion source
062e3dfc2b80fdf3b40e3b052bc27200915fe2eb, the stage0 language dependencies,
Rust 1.99.1 build-std for aarch64-unknown-linux-gnu and the Pi Debian
glibc 2.36 runtime. No retired VM sources are installed into the native
repository. The binary is not a musl-native Alpine build.

On the Zero 2 W a real PTY under a 128 MiB per-process virtual limit
reported descriptor 5 and a 34852 KiB high-water mark in the linked
process. The first frame appeared at 4.74 seconds. Resizing from 80 to
68 columns, selecting Compact and quitting restored the original termios.
This local delegation test did not provision a production signer on the Pi.

The initial display test failed. Automatic detection reported
no EDID or modes. A temporary digital override produced an active TMDS
encoder and an 800 by 600 XR24 scanout. The operator saw no picture.
Automatic detection was restored. Do not count a framebuffer as proof
of visible output.

## Native Zero 2 W qualification

After replacing the display connection, automatic HDMI detection returned
a 256-byte EDID. The operator identified all four MNCS profile controls on
the physical display. The subsequent native session ran on the same
connector at 800 × 600, 60.32 Hz, XR24, with no forced mode. The SDL
process peaked at 79,908 KiB RSS. This second run verified scanout and
the native process tree. The visual confirmation was on the earlier build.

Under a 128 MiB per-process address-space limit, the new ARM64 terminal
used 19,072 KiB peak RSS at first observation. The first PTY frame took
7.63 seconds during concurrent display testing. Descriptor 5 survived
resize from 80 to 68 columns, Compact selection and clean restoration.
The Debian ARM64 build uses glibc and requires SDL2 for graphics.
The operator-approved trust domain has separate root-owned evidence
and replica keys on one Pi. This provides no independent host redundancy.
No live service consumes this domain. No application grant was issued.
The positive signature and revocation tests used an isolated test provider.

## Reproduce the Linux builds

The pinned policy in devices/descriptor.mncs is a byte-for-byte export of
src/vm/descriptor.mncs from mncs-vm f707b0853752e66c3020973c591611eb79584f71.
Review policy changes in the owning repository and update the export and
SHA-256 pin together. No VM checkout or executable is needed to build
the desktop, render pixels or compile profiles. The compiler tooling still
encodes its intermediate representation in the canonical artifact format.
Run tests/desktop-native-build.sh after bin/mncs-build-devices.

For ARM64 musl, first build the host tools and atlas. Run
`devices/alpine.sh SYSROOT EMPTY_SCRATCH NEW_PACKAGE` with an Alpine
aarch64 sysroot, an empty Environment scratch allocation and a new
destination. This uses clang, lld, rust-src, Cargo build-std, musl-dev,
libgcc, SDL2 development headers and Linux headers. Use a matching
Alpine root with Bash, jq, GNU coreutils, util-linux, procps-ng, gawk,
sed, Git and SDL2 compatibility libraries. From the extracted tree run
`mncs-tui/bin/mncs-desktop --vm-tty=5 5<>/dev/tty` or
`mncs-tui/bin/mncs-desktop --graphics`.

The optional Fedora user timer mncs-terminal-evidence.timer refreshes
public reports from the Pi every ten minutes while the user manager
runs. The checkpoint and pinned keys survive refreshes. It accepts no
grant request. An expired epoch can only advance to a denial, and a
failed refresh leaves the provider subject to its normal freshness limit.
A new application, revision or session needs its own operator decision.

## Managed desktop and lease maintenance

Use `bin/mncs-managed-desktop` from the granted checkout. The operator
profile at ~/.config/mncs-terminal-trust/desktop.json contains the schema
mncs.managed-desktop/1, session, consumer, claim, revision and expires
(Unix seconds). The provider.json next to it pins the independent
verification keys and checkpoint. A local profile never constitutes a grant.
The resident worker opens the verified Environment Store before touching
the terminal. Each call reloads the session and checks the live claim,
checkout and provider. Positive decisions are discarded if the Store
generation changes during verification. Neither approvals nor signatures
are cached. The private client only routes the exact two execute targets.
All other operations remain with the installed Environment CLI.

Run with --check for ten terminal preflights and --check-evidence to test
a damaged signature on a disposable provider copy. The optional operator
timer runs --renew-lease. It renews only a still-held claim with the same
session, checkout, branch and pair of paths after both provider checks.
It uses the Store generation as a fence and never issues or extends a
signed permission. A released or expired claim needs operator intervention.

## Persistent Pi Zero 2 W

The device scripts in devices/pi use an Alpine aarch64 root under
/var/lib/mncs-alpine/root on the existing second ext4 partition. The
initramfs mounts the root and the root-only trust directory separately.
The desktop runs as UID 1001 with local input and video groups. Its state
is in /home/workspace/.local/state/mncs-tui. BusyBox init restarts the
workspace after exit. The operator has key-only SSH access and the
limited boot and evidence commands configured during installation.

Test the assembled payload with a one-time tryboot before promotion.
Use `sudo -n /usr/local/sbin/mncs-boot status` to check the display and
processes. Only accept and promote a verified trial. To return to Debian,
run `sudo -n /usr/local/sbin/mncs-boot debian` then
`sudo -n /usr/local/sbin/mncs-boot restart`. Offline, copy mncs5/debian.txt
over config.txt on the FAT partition. This restores the original boot
selection. The Debian RGB matrix service is inactive while Alpine runs.

## Interactive Alpine candidate · 2026-12-30

The graphical desktop consumes the same twelve Control records for pixels
and pointer targets. The sidebar starts at (8,8), uses 124 by 25 pixel
buttons on a 28 pixel pitch and ends at y=341, exclusive. The content
starts at x=140. A 36 pixel status row spans the full width. The smallest
admitted device is 780 by 390. The existing toolbar call carries no extent,
so its spacing is fixed across the supported range. Only the scene function
supports smaller off-device extents. The old SDL replay in tests/desktop-screen.sh
still clicks the old horizontal positions. For the same actions use the
centres (70,48), (70,132), (70,188) and (70,272) for Develop, Apply,
Workspace and Menu. The native sidebar_and_content case checks all twelve
keys and the layer bounds at five sizes.

The input functions separate desktop interpretation from terminal data.
route_input consumes up to 24 bytes for a focused terminal. It returns no
desktop action even when the provider is unavailable. Pass text packets
unchanged, including UTF-8 fragments. For physical keys, terminal_key
encodes control letters, Enter, Backspace, Tab, Escape, the four arrows,
Home, End and Delete. The application cursor flag selects SS3 instead of
CSI for cursor keys. These functions provide no process or device authority.
The old key_event entry retains desktop focus. The current Alpine Go loop
still consumes console input and cannot supply full keyboard modifiers,
a focused PTY handle or a separate text channel. No interactive shell is
enabled by this change.

Run the desktop suite with the existing native launcher from this checkout.

    mncs-gen10 test tests/native/desktop.mncs --library applications --library ../mncs-test/native --library ../mncs-stdlib/library --format text
    bin/mncs-build-devices --terminal
    tests/desktop-native-build.sh
    tests/desktop-session.sh

Before activation, compare target/devices/terminal --identity with the
source digest and the exact managed device manifests. The managed launcher
also requires the approved clean Git revision. Coordinate a new signed
authorization and lease handoff with the owner before changing that checkout.
Keep its approved executable and existing grants together. The Alpine
companion builder inherits the terminal and build identity from its signed
predecessor. A policy-only rebuild cannot update this code.

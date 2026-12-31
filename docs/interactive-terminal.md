# Foreground PTY console

This opt-in MNCS application attaches to two real shells owned by the caller.
The operator must trust the application with interactive shell authority.
The process grant restricts the executable to tmux. It does not sandbox the
shell or the commands typed into it. Use only a private, trusted directory
with a dedicated server, never a shared socket or a privileged account.
Input travels as hex arguments, so do not type secrets into this prototype.

Use an experimental Gen-10 CLI with the existing Unix foreground terminal
patch and its matching runtime library. The installed CLI may lack
`--grant-terminal`. Supply the native application, process, terminal, sha256
and encoding modules from the matching build. From a fresh private directory
with absolute paths in TUI, CLI and LIB, create the initial shells and attach.

    tmux -S "$PWD/pty.sock" -f /dev/null new-session -d -s mncs -x 70 -y 10 /bin/sh -i
    tmux -S "$PWD/pty.sock" new-session -d -s aux -x 70 -y 10 /bin/sh -i
    "$CLI" run-app "$TUI/applications/pty_console.json" --library "$LIB" --grant-terminal terminal --grant-process process_capability=/usr/bin/tmux --step-budget 30000000

Alt-1 and Alt-2 select sessions when received as a complete two-byte packet.
Ctrl-] detaches even within a read. Later bytes in that read are discarded. The shells stay alive. Ctrl-C goes to the active PTY.
Reattach from the same directory. Exit each disposable shell when finished.
Losing a pane can end the view. No login service or startup entry is created.

The console reads at most 1024 bytes per event and forwards 24 bytes per
provider request. It redraws sanitized capture text on input and one-second
timeouts, with a maximum of 1024 iterations and a separate evaluator budget.
Viewport limits are 20–96 columns and 3–10 rows. It needs two extra terminal
rows. This path does not reproduce full-screen cursor position or styling.
The separate terminal_surface module handles streaming control sequences
and captured visual rows for the graphical client. It supports basic cursor
movement, erase, wrap, scroll and printable ASCII. Color, selection, full
Unicode, alternate screen and scrollback navigation remain open.

Run the pure tests from the repository root with sibling library checkouts.

    mncs-gen10 test tests/native/terminal_surface.mncs --library applications --library ../mncs-test/native --library ../mncs-stdlib/library --format text

For the integration workload start only the disposable mncs session above.
Call tests.pty::exercise in tests/native/pty.mncs with its absolute working
directory as a byte sequence and the same tmux process grant. It changes
the primary shell directory, interrupts a foreground sleep and creates and
closes aux. Inspect the returned captures and identity fields as well as
the operation flags. The flags alone do not assert the observed shell output.
The application is independent of the signed desktop launcher and grants.

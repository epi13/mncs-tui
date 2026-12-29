# mncs-tui

<!-- MNCS:generated:begin -->
## Project entry

Machine-native terminal UI framework for MNCS with constraint layout, structured rendering, input decoding, session transitions and bounded byte projection.

```bash
bin/mncs-tui terminal-projection --format json
```

```bash
bin/mncs-desktop
```

Declared capabilities (declarations do not establish execution health):

- `terminal-ui/0.1.0` — mncs-library (experimental)

Semantic sources and ownership: `.mncs/projections.json`.
<!-- MNCS:generated:end -->

Machine-native terminal UI framework for MNCS, built around first-class geometry, constraint-based layout, structured rendering, and efficient terminal interaction.

> **Status: experimental semantic vertical slice.** `mncs-tui` has validated MNCS source for typed geometry, bounded constraint solving, structured cells/frames, damage projection, generic events, composable widgets, focus, hit-testing, terminal command planning, and bounded chart primitives. Session transitions and terminal bytes are native. A caller with a terminal capability must perform physical I/O.

## Resident desktop

Run `bin/mncs-desktop` on Linux. Press `2a` for development and `m` for the menu. List registered capabilities with `bin/mncs-desktop --catalog`. Use `--start=review` and `--attach=review` for a persistent activity. See the [desktop guide](docs/desktop.md) for native compositions, signed operations and qualification.

## Why this project exists

Terminal UIs are a useful stress test for a machine-native language because they combine continuously changing state with strict spatial relationships. A conventional implementation often reduces a view to strings too early and then reconstructs widths, offsets, clipping, focus, and damage by hand.

`mncs-tui` keeps the semantic structure visible for as long as possible:

```text
application state
      ↓
widget tree + event state
      ↓
constraint graph and resolved rectangles
      ↓
structured cell/frame model
      ↓
diff against the previous frame
      ↓
terminal projection
```

The important fact is the resolved geometry. A widget has a rectangle, a parent, siblings, constraints, focus state, and rendering intent before it becomes terminal text. Resizing therefore re-solves a spatial model instead of making every application recalculate character offsets.

## Design commitments

- **Geometry is first-class.** Points, sizes, rectangles, anchors, clipping regions, and hit regions remain typed data.
- **Layout is constraint-based.** Fixed, intrinsic, minimum/maximum, proportional, and grow/shrink behavior are expressed as constraints and solved centrally.
- **Rendering is structured and diff-based.** Widgets produce semantic cell/frame data; the terminal adapter computes a bounded damage set against the previous frame.
- **Input is an event stream.** Key, mouse, paste, resize, focus, and terminal lifecycle events are typed observations with explicit normalization boundaries.
- **Widgets are composable.** Containers, text, lists, tables, panes, overlays, forms, and status regions share lifecycle and geometry contracts.
- **Uncertainty stays visible.** Unsupported terminal features, ambiguous input, layout overflow, and incomplete upstream language support are reported rather than silently approximated.
- **The language remains the authority.** Missing spatial or event semantics should feed back into `mncs-language`; editor/agent affordances should feed back into `mncs-language-service`.

## Repository layout

```text
src/
  geometry.mncs     hit-regions, viewports, anchors, and clipping over mncs.core.geometry.v1
  layout.mncs       bounded constraint solver (fixed/intrinsic/grow, min/max, remainder)
  render.mncs       cells, frames, branchless damage via vec/mask/select
  events.mncs       typed Key/Mouse/Resize/Paste/Focus/Quit with Unknown preservation
  widgets.mncs      container/text/list/table/status with intrinsic sizing and focus
  focus.mncs        focus identity, traversal, hit-testing, and event dispatch
  terminal.mncs     lifecycle, alt-screen, cursor, style, and damage→commands
  charts.mncs       bounded sparkline levels and glyph semantics
examples/
  first-layout.mncs small rectangle fixture (bootstrap)
  full-demo.mncs    integrated demo exercising layout→render→diff→focus→terminal
  focused_tests.mncs bounded semantic regressions for layout, render, tree, and events
  family_status.mncs status-board projection over caller-supplied snapshots (codes in, verdicts/counts/glyphs/selection out)
  backend-repro.mncs minimized research-backend regression fixture
tests/native/     native mncs-test property suites (framework laws, projection contracts)
tests/corpora/    backend fixtures with explicit outcomes
docs/
  architecture.md   semantic pipeline and ownership boundaries
  roadmap.md        staged implementation plan and explicit non-goals
  contributing.md   development workflow and upstream feedback rules
  native-testing.md two-layer verification model (corpora plus native suites)
```

`src/` modules are now substantial MNCS implementations (Profiles 0.8 and 0.18, bounded data, `select`/`vec`/`mask`). The upstream `mncs.core.geometry.v1` (in `mncs-stdlib/library/core/geometry.mncs`) is the canonical primitive store; `mncs.core.partition.v1` owns weighted integer allocation; and `mncs.std.ansi.v1` owns ANSI/VT sequence meaning. `mncs_tui.geometry`, `mncs_tui.layout`, and `mncs_tui.events` adapt those authorities with TUI-specific contracts rather than duplicating them.

`src/session.mncs` decodes bounded packets and sequences acquisition, screen entry,
cleanup and restoration. `src/projection.mncs` clips scalar runs, emits cursor and
style changes, and rejects malformed or control glyphs. Supply one decoded UTF-8
scalar per draw and retain the previous style only after a successful write.

The [Unix comparison](https://github.com/epi13/mncs-reference-studies/tree/2a8531d663339344d59dc0479f746fa9394dcec9/experimental/native-oracles/mncs-tui)
preserves the old Rust crate. This version supplies no Cargo package or live
TTY driver. Raw mode, polling, window-size queries, byte writes and restoration
require an external provider. Consumers of the old crate must retain their pin
until they can supply those effects.

## The target model

An application should be able to describe a view in terms close to this:

```text
window
 ├─ header   height: intrinsic
 ├─ body     height: grow
 │   ├─ nav  width: 24
 │   └─ main width: grow
 └─ status   height: 1
```

The framework should retain the relationships that this description implies:

- `body` owns the remaining vertical space;
- `nav` is left of `main` and has a minimum width;
- `status` occupies one row at the bottom;
- every child rectangle is clipped by its parent;
- a resize invalidates layout and only the affected frame regions;
- input dispatch follows hit-testing and focus relationships, not raw coordinates in application code.

## Language and service feedback loop

`mncs-tui` deliberately has two upstream feedback channels.

### `mncs-language`

Use this repository to identify language-level pressure such as:

- recursive or aggregate geometry values and invariants;
- bounded constraint solving and overflow behavior;
- identity-preserving tree transformations;
- explicit terminal/resource effects;
- event-state transitions and cleanup guarantees;
- diff correctness and backend realization contracts.

When the framework needs a semantic capability, propose it in `mncs-language` and consume the authoritative API here. Do not create a second geometry, effect, or verification ontology in this repository.

### `mncs-language-service`

Use the service repository for resident analysis and interaction needs such as:

- `.mncs` syntax and semantic diagnostics;
- navigation across widget/layout declarations;
- hover and context packets for geometry relationships;
- candidate analysis for alternative layout or rendering designs;
- semantic tokens and editor support for the TUI vocabulary.

The service may index and explain the framework, but it must not become the semantic authority for layout or terminal behavior.

## Development

The language is evolving, so begin with source review and fixture validation:

```bash
git clone https://github.com/epi13/mncs-tui.git
cd mncs-tui
```

Use Gen-10 (mncs-gen10 on PATH) with the sibling `mncs-stdlib` and `mncs-test` checkouts.
The command above runs the terminal suite. See [native testing](docs/native-testing.md)
for the full inventory. CI builds the pinned bootstrap and checks all five backends.
On Windows use `mncs-gen10.exe run-launcher bin/mncs-tui terminal-projection --format json`.

The board accepts observations from its caller. Atlas, Commons, Store and Forge
retain authority over their data. See [projection ownership](docs/architecture.md).

Before proposing a change, read [the architecture](docs/architecture.md) and [contributing guide](docs/contributing.md). Every new capability should state whether it is an application concern, a framework concern, a language concern, or a service concern.

## Non-goals for the bootstrap

This first scaffold does not promise:

- a stable public API or compatibility policy;
- a complete terminal emulator or escape-sequence implementation;
- a production-grade constraint solver;
- unrestricted concurrency or unbounded event processing;
- automatic terminal capability detection without explicit evidence;
- visual output being equivalent to semantic correctness;
- replacing Bubble Tea, Bubblewrap, or other mature terminal UI systems today.

The goal is a coherent proving ground for whether MNCS can make spatial relationships, rendering deltas, event effects, and verification obligations easier to express, inspect, and evolve.

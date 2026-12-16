# layout-design v1

A native diagram canvas that a person and an agent share: a Mac app first, then iPhone, iPad and Vision Pro, then the web, all on one Swift engine.

This file holds the working rules only. How the project works is documented in `docs/`, starting at `docs/README.md`.

## Rules

1. **The owner signs off structure before code.** A new module or target, a dependency between targets, a new module's public interface, the folder layout and anything custom in the UI are each proposed with a picture and a recommendation, and built after a yes. The shape of a piece inside a signed-off module is the lead engineer's call.
2. **Native first.** Use the system's own controls and mechanisms, as Apple's current documentation describes them, before building one. Keep what the system gives by default. Custom UI needs the owner's sign-off; the parts signed off so far are listed in `docs/app-window.md`.
3. **Looks like a Mac app.** Liquid Glass, SF Symbols and system materials before anything hand-drawn. No accent bar or stripe down the left edge of anything.
4. **Canvas input.** The pointer is the arrow. A drag on empty canvas selects, a drag on a box moves it. Pan and zoom come from trackpad gestures only.
5. **macOS 27 minimum, v2 in mind.** A choice that only works on a Mac is flagged to the owner, not made quietly.
6. **Start empty.** Nothing comes over from the earlier plugin or the draft branch in bulk: one piece at a time, with a reason, after the owner's yes. The earlier plugin's diagram files are never read or migrated.
7. **Module boundaries.** A `Core` module imports only other `Core` modules, never Foundation. App and Agent depend on Shared, never on each other.
8. **Only the diagram is saved.** No zoom, selection or history in the file.
9. **Nothing moves by itself.** After the first automatic layout, only what the person drags moves.

## Building and testing

- Open only `LayoutDesign.xcworkspace`, through the Xcode MCP tools, with scheme `LayoutDesign`. Never run `swift build`, `swift test` or `xcodebuild` in the shell.
- Add every new module and test target to the shared scheme, then confirm its tests appear in Xcode's test list. A target missing from the scheme never runs and still looks green.
- Never let `XcodeOpenWorkspace` time out, and never retry one that did. Prove a project change in a scratch copy of the tree.
- Commits pass `.githooks/pre-commit` (format, then strict lint). Never bypass it.
- Held-out layout samples are sealed until the code they judge is frozen. Never open `NoteSamples+HeldOutSecond.swift`.
- Anything that clicks, types or drives the app's UI runs in a virtual Mac, never on a machine someone is working on.
- The rest is in `docs/building-and-testing.md`.

## Docs

Read the doc for an area before changing it, and update it in the same commit when behaviour changes. A doc says how the area works now. It is not a record of decisions: no dates, no history, no notes on who decided what. That is what git is for. This file changes only when a working rule changes.

## Development

Development is plain test-first; acceptance lives in the tests. The project is not use-case driven.

Rules for one machine, such as private skills and tools, go in `CLAUDE.local.md`, which is not committed.

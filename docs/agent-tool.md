# The agent's tool

The agent reaches a diagram through one program, `canvas`: `canvas mcp` serves the tools over MCP on stdio, `canvas hook prompt` prints the person's edits as context for the next prompt, and `canvas watch` prints a line when the person changes a diagram the agent has seen.

`Agent/Plugin/` is the Claude Code plugin; its server, hook and monitor run `libexec/canvas`, a `sh` launcher that `exec`s the app's `Contents/Helpers/canvas` (`LAYOUT_DESIGN_APP` or `LAYOUT_DESIGN_CANVAS` overrides), else exits 1. `.claude-plugin/marketplace.json` lists it. Its skills, one folder each in `skills/`:

- `diagram`: when and how to draw; lists the recipes.
- `diagram-process-flow`: a flow chart.
- `diagram-modules`: a code repo's areas and which uses which.
- `diagram-request-sequence`: a call sequence, in Mermaid.
- `diagram-data-model`: tables, in Mermaid.
- `diagram-deployment`: where it runs.

The packaged app carries the tool, at `LayoutDesign.app/Contents/Helpers/canvas`, using the app's own `Contents/Resources/Shared_MermaidRender.bundle` (`scripts/package-app`, see [building-and-testing.md](building-and-testing.md)). The helper is not sandboxed; the app never starts it and shares no code with it.

`canvas --version` and `initialize` report `AgentMCPServer.version`, the same string as the app's `MARKETING_VERSION`.

```text
   agent ──▶ canvas ──▶ Shared ──▶ .diagram file ◀── Mac app ◀── person
               └──── live notes (display only) ────▶┘
```

## The tools

- `open_diagram`: makes or opens `<project>/diagrams/<name>.diagram` and shows it.
- `list_diagrams`: lists the project's diagrams.
- `get_diagram`: reads the diagram as JSON, without positions.
- `set_diagram`: replaces the whole diagram.
- `add_nodes`: adds boxes, groups or plain shapes.
- `update_node`: changes fields of one box, group or shape.
- `add_edges`: adds arrows between boxes.
- `update_edge`: changes fields of one arrow.
- `add_note`: adds a note, free or pinned to a box or arrow.
- `remove_items`: removes items and what cannot stand without them.
- `set_mermaid`: adds or replaces a Mermaid block, once Mermaid has drawn it.
- `get_changes`: tells what the person changed.
- `close_diagram`: stops the news about a diagram.
- `get_picture`: draws the diagram, or part, as a PNG.

`AgentToolCatalogue` holds the schemas. The project is `CLAUDE_PROJECT_DIR`, else the working directory.

A malformed call is a JSON-RPC error; a failed call answers `isError` with a sentence naming the fix (`AgentToolError`).

A `.diagram` file is untrusted: a fault is named by its place (`figures[0].notation`), never its value. Text shown in a sentence or news line (`ShownText`) loses line breaks and quotes, cut to 48 UTF-16 units (40 in news).

## How a write works

Every write goes through `AgentToolRunner.updateDiagram` and `CoordinatedDiagramFile`: one coordination whose write is for merging (so an open app saves the person's edit first) reads the file, applies the batch with `Diagram.applyingFromOutside(_:measurer:)` (nothing drawn moves; each new item is saved where it lands), and writes atomically, so an open window reloads. A batch is all or nothing; a change that alters nothing writes nothing; past `AgentMCPServer.deadline` the tool writes nothing.

## Mermaid blocks

A block is a figure whose notation is `mermaid` ([mermaid.md](mermaid.md)): one card no arrow or note attaches to.

`set_mermaid` renders first, light; blank text, text over 20,000 UTF-16 units and text Mermaid cannot draw (with its message) are refused, writing nothing. One update then adds a block, id from the title (else `mermaid-1`), or replaces the block with the id, keeping its place and, unless given, title. Its size is the picture's, scaled within 40 to 2000 a side (`MermaidBlockSize`).

`get_diagram` lists blocks under `mermaid`, `remove_items` removes them, `set_diagram` keeps them, and other writes refuse a block's id. `get_picture` paints each block's picture, or its failure message. It starts new texts for at most 20 s (`drawingBudget`); blocks not started are painted "Not drawn" and counted in the answer.

Each text's outcome is kept (`MermaidAnswerCache`: 64 answers, 32 MB, oldest out), except a failure that may pass (a missing library, `paused`). Every `await` in a call comes before anything it tells: another call may run meanwhile.

## Edit news

The tool compares the file with its seen copy: the diagram this reader last saw, cached with the last summary told (`SeenDiagramFolder`).

A net summary (`ChangeSummary`) is told, and the diagram marked seen, by a write's answer, `get_diagram`, `get_picture`, `open_diagram`, `get_changes` (which repeats the last summary), the hook before each prompt, and the watcher once a changed file stays still (`WatchSchedule`).

A line names an item by its old name (`renamed api "API" to "Gateway"`). No line or answer uses `<`, `>` or `&`, which harnesses escape.

A write's seen copy is the diagram written, so the agent's writes never come back as news. A diagram never opened tells nothing. `set_diagram` is refused while the person has unseen changes.

`close_diagram` keeps the seen copy but hides it from the hook, watcher and `get_changes` until `open_diagram` tells what changed since.

The hook reads with a short deadline, else plainly, and prints nothing on failure. The watcher looks only at modification times until it reads, since a coordinated read makes the app save, and stops when its Claude Code process ends. Both end with `DiagramNews.advice`.

## Pictures

`get_picture` draws with the shared picture maker (`ScenePictureDrawer` over DiagramPictures' `DiagramPicturer`), the app's painter, always light. `PictureScale` keeps each side at most 2000 pixels; a diagram too big to read so is refused, asking for a focus. `focus` takes ids of boxes, groups and blocks to frame.

## Who is here

`canvas mcp` tells the Mac app who is connected and what they do (`PresenceReporter` over AgentPresence's `DistributedPresenceChannel`). Its name is the client's `title`, else `name`, else "An agent", beside a random id and the tool's pid.

- `here` on `initialize`, every 5 s, and when `open_diagram` or `close_diagram` changes the open set.
- `working` when another call naming a diagram starts, with the tool and the item ids its arguments name or make; `idle` when it ends, failed or not.
- `leaving` when standard input ends.

A diagram travels as a `DiagramFingerprint`, the SHA-256 of its resolved path: no path, no content. Limits: name 60 characters, id 64, tool 40, 20 diagrams, 50 items of 120, 16 KB of JSON; the tool cuts, a listener drops. A note never fails or holds up a call; the hook and the watcher send none.

## The reader

A reader is the session's main Claude Code process, so the server, hook and watcher share seen copies. `ProcessReaderResolver` finds its id: the parent process for `canvas mcp` and the hook, `CLAUDE_PID` (else the parent) for `canvas watch`; `CANVAS_READER` overrides. The server forgets its reader's seen copies on start, as process ids are reused.

## Rules that must hold

- The tool changes a diagram only through `Diagram.applyingFromOutside`, inside one coordinated update that writes for merging.
- A seen copy only becomes a diagram that was read and told; a lost race tells a change twice, never loses it.
- Each person's edit is told once per reader.
- stdout of `canvas mcp` carries protocol frames only; the system's `open` runs on the null device.
- Nothing in `canvas mcp` blocks the main thread; the hook and watcher never reach a renderer.
- Outside libraries (MCP and the argument parser) live in the Agent package only.

## How it is tested

`AgentMCPTests` runs each tool in a temporary project, with mocks, and `EditNewsRuleTests` the edit-news rules; `AgentCLITests` covers the commands and reader; `canvasTests` speaks JSON-RPC to the built `canvas`, with and without the bundle. The VM checks that an open app saves first.

## Known limits

- An edit made between the app's save and the window's reload is replaced by the reload; it stays in Undo as the state before the Outside Change step.
- The app takes the tool's change as a reload.

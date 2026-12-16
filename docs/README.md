# Documentation

How layout-design v1 works. Each doc describes its area as it is now.

| Doc | What it covers |
|---|---|
| [architecture.md](architecture.md) | The three parts, every module, and what may depend on what |
| [agent-tool.md](agent-tool.md) | The `canvas` program and plugin: the agent's tools, how a write works, edit news, pictures |
| [diagram-model.md](diagram-model.md) | The diagram's data and rules, edits, presets, and the saved file |
| [layout.md](layout.md) | Automatic layout, and how it is scored |
| [drawing.md](drawing.md) | From a diagram to a scene to pixels |
| [mermaid.md](mermaid.md) | Mermaid text to a vector picture: the web view, deadlines and cancellation, limits, what a release ships |
| [mermaid-page-locks.md](mermaid-page-locks.md) | The two locks that keep the Mermaid page from fetching anything, and what each stops |
| [app-window.md](app-window.md) | The window, toolbar, pan and zoom, and the signed-off custom parts |
| [agent-flags.md](agent-flags.md) | Agents' flags on the canvas: where they sit, how they move, what paints them |
| [grid.md](grid.md) | The dotted grid: its rule, how it is painted on the canvas and through a redraw, its menu item and setting |
| [outside-changes.md](outside-changes.md) | How a change from outside reaches the canvas, plays, and waits |
| [document.md](document.md) | How the Mac's document system owns the file: saving, undo, reloading |
| [canvas-interaction.md](canvas-interaction.md) | Selecting, dragging, resizing, connecting, undo history |
| [snapping.md](snapping.md) | Snapping a drag to other boxes and to the grid, and the View menu items that switch each |
| [quick-look.md](quick-look.md) | The Quick Look preview and thumbnail extensions, and the shared picture maker they use |
| [canvas-commands.md](canvas-commands.md) | Text editing, the Edit menu, clipboard, insert, the edit bar, Arrange, Export |
| [building-and-testing.md](building-and-testing.md) | Building, testing and linting, and the Xcode server's pitfalls |

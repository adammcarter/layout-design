# Canvas commands

Text editing on the canvas, and how the menus, toolbar and edit bar change or export a diagram. Gestures, pinning and undo history: `canvas-interaction.md`.

## How it works

```
Edit menu (system)   Insert / Arrange menus   Toolbar        Edit bar
      |                     |                    |              |
 responder chain       InsertItem /         ToolbarAction  SelectionBarAction
      |                ArrangeItem              |              |
 CanvasScrollView           \___________________|______________/
 (CanvasEditing)                        |
      \_____________________ LiveDiagram (AppUI) _______________
                                        |
                    CanvasSession builds the batch (CoreBehaviour)
                                        |
                    commit: one history step, one undo registration
```

Every command that changes the diagram (all but Copy, Select All, Undo and Redo) asks `CanvasSession` for a batch and commits it with `LiveDiagram.commit(_:as:)` as one named step, with the pins for unplaced items (a whole-diagram Tidy Up clears places instead). Table types (`InsertItem`, `ArrangeItem`, `ToolbarAction`, `SelectionBarControls`) hold each control's title, symbol, shortcut, enabled state and action. Commands that change the drawing hold the canvas first (`CanvasZoom.holdForChange()`, `holdForCommand`) so what stays keeps its place. Commands are ignored while a drag, link or text edit is under way.

## Text editing in place

A double-click, or a new item from Insert or Group, starts a `TextEdit` on a shape's title, a note's text or an arrow's label. The painter always draws the text. `CanvasTextEditing` lays one system `NSTextView` exactly over it, with the painter's metrics and `WordBreaks`, in a clear colour, so the person sees the painter's glyphs with the system's caret and selection.

Each keystroke (`TextEditOutcome.changed`) re-lays the diagram, so the item re-flows as typed; the saved batch is the last preview. Return or losing focus ends the edit; Escape cancels; a note takes Option-Return as a line break. When an edit ends, nothing is selected and focus returns to the canvas.

An empty text keeps its room (`ShapeMetrics.blankLineWidth`). While the window is not key the control shows no selection, since AppKit would paint an opaque one over the glyphs. Writing Tools are off. The control has its own undo while typing; the saved edit is one step, "Typing".

## Edit menu

Its items send `undo:`, `redo:`, `cut:`, `copy:`, `paste:`, `delete:` and `selectAll:` down the responder chain. `CanvasScrollView` answers these only while it is first responder, so text fields elsewhere keep their own. It asks the model through `CanvasEditing` over `CanvasCommand`, which `LiveDiagram` implements, and renames Undo and Redo for the step ("Undo Move"). Delete and forward delete with no modifier delete the selection.

Delete removes each selected item with what goes with it (`CanvasSession.deletion(on:of:)`); its reverse restores everything in list order.
## Clipboard

Copy builds a `DiagramFragment`, a valid `Diagram` holding the selected shapes, every shape inside a selected group, every arrow whose two ends are copied, every note that is selected or pinned to a copied item, and every selected figure, whole. It goes on the pasteboard under one private type (`DiagramClipboard.itemsType`). Paste gives new readable ids (a figure's from its title, else its notation numbered, `mermaid-1`), re-points containers, ends and pins, and offsets each item by `DiagramFragment.pasteOffset` times the paste count, reset when the pasteboard changes. The pasted items become the selection. Cut is Copy then Delete, as one step.

## Insert and the Add a Box popover

The Insert menu lists the eight box kinds (Choose Kind... first), four plain shapes, Text, Note and Connect. A new item lands mid-view (`CanvasZoom.visibleArea`) or at the nearest free spot, selected, its text in edit. A note with one shape or arrow selected is pinned to it. Connect joins exactly two selected shapes.

The "Add a Box" popover (`KindPicker`, state in `AddBoxPopover`) is a grid of the eight kinds, tinted as the canvas draws their icons. The toolbar's Box button toggles it; Choose Kind... opens it.

## Toolbar

`DiagramToolbar`: each button does what its menu twin does. Undo and Redo name the step in their tooltips and dim while the window is busy.

## Arrange

- **Bring to Front / Send to Back** reorder selected items within their own list (`DiagramEdit.reorder`). Frames are always drawn behind other shapes, outer before inner. Dimmed when the drawing would not change.
- **Align** (two or more items, figures among them) and **Distribute** (three or more; the outer two stay) give each item its own offset through `ItemMoves`.
- **Group** wraps selected shapes that share one container in a new group and edits its name. **Ungroup** removes selected groups; their children move up a level, stay where drawn, and become the selection.
- **Tidy Up** is the only command that moves what the person did not. With nothing selected it clears every saved place, figures' too, so the layout runs again. With shapes selected it lays out just those as their own diagram, and `TidyPlacement` finds a clear spot for the block near its old one; a block already laid out stays put.

## Export

File ▸ Export as PNG… (`fileExporter`) follows Share in its section (`ExportCommands`); the system's Share menu shares the file. It hands over a `DiagramPNG` as data, drawn on demand by `ScenePicture`: the whole diagram as the window shows it, at 2 pixels a point, less to keep each side within 8,192 (`PictureExport`), named for the document. No selection or marks; nothing saved or undoable. Dimmed with nothing to draw or no window.

## Edit bar

A glass capsule, bottom middle, clear of the zoom pill (`SelectionBarPosition`). It shows whenever something is selected, except during a text edit or an armed link, and dims during a drag. `SelectionBarControls` picks its controls: Kind for one kind box or plain shape, Status for shapes and arrows, then Add a note, Connect and Delete as they apply. A selected figure counts, so a box with a figure is not a box alone. New controls join as `SelectionBarItem` cases. It fades, or appears at once under Reduce Motion.

## Rules that must hold

- Never replace the system's command groups; the canvas answers only as first responder.
- Titles, symbols, shortcuts and enabled state come from the table types; views never keep their own copies.
- Each command is one commit and one named step.
- `CoreBehaviour` never names a preset; `AppUI` passes templates.
- The painter draws edited text; the control supplies only caret, selection and input.

## Where the code is

- `CoreBehaviour`: `Models/Session` (`CanvasSession` extensions, `TidyPlacement`), `Models/Clipboard` (`DiagramFragment`).
- `CanvasView`: `CanvasScrollView+Keyboard`, `CanvasTextEditing`, `CanvasEditing`, `CanvasCommand`.
- `AppUI`: `Commands` (Insert, Arrange, Export), `Models` (the tables, `DiagramClipboard`, `LiveDiagram+*`, `Export`), `Views/Toolbar`, `Views/Selection`.

## How it is tested

`CoreBehaviourTests` covers every batch builder and `TidyPlacement`. `CanvasViewTests` sends Edit actions and keys to the first responder and pins text editing by pixels and caret positions. `AppUITests` covers the tables, `LiveDiagram` commands on a private pasteboard, the bar position and the exported picture.

## Known limits

- A selection of only figures gets no edit bar.
- Text being edited does not scroll the canvas to follow the caret.
- A run of spaces in a note is drawn as one, so the caret can sit a space out.
- Tidy Up jumps items to their new places; it does not animate.
- Tidy Up's enabled check runs the whole computation at each menu validation.
- Cutting an arrow alone deletes it but copies nothing.
- The canvas writes English "Undo" and "Redo" onto the system items.

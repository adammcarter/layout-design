# Canvas interaction

How a person selects, drags, resizes, snaps and connects on the canvas, and how each change becomes one undo step. Menus, toolbar and edit bar are in [canvas-commands.md](canvas-commands.md).

## How it works

```
CanvasScrollView         mouse down / drag / up, double-click
      |  PointerInput    (scene units, slop = CanvasScrollView.clickSlop / zoom)
      v
CanvasSession            selection, press, drag, resize, link, selection box, text edit
      |  edits(on:)      the batch the gesture would save now
      v
LiveDiagram              shown(_:) previews the batch; on release it commits:
      |                  apply -> show -> document.hold -> history.record -> undo manager
      v
DiagramDocument          the system document; holds only committed diagrams
```

`CanvasSession` is plain Swift, one per window, never saved. While the button is down the window draws `session.shown(diagram)`, the diagram with the gesture's batch applied. On release that batch is committed in the same event.

| Gesture | Result | Type |
| --- | --- | --- |
| Click an item | Selects only it; Shift toggles it; empty canvas clears. | `CanvasSession` |
| Drag from empty canvas | Selection box. | `SelectionSweep` |
| Drag a shape, note or figure | Moves it, or the whole selection if it is selected. | `ItemDrag`, `ItemMoves` |
| Drag a handle | Resizes the one selected shape. | `ShapeResize` |
| Drag from the link dot | Draws an arrow to another shape. | `ShapeLink` |
| Double-click | Edits the item's text in place. | `TextEdit` |

## Hit-testing and selection

A press tries resize handles first, then the link dot, then items. `DiagramScene.item(at:reach:)` answers the topmost item: a note's card, a figure's card, an arrow's label, a shape, an arrow's line, then a frame, inner before outer. Ellipses and diamonds are hit only inside their outline. Arrows can be selected but never dragged.

The selection is one set of ids covering shapes, notes, figures and arrows, drawn in the accent colour. With exactly one shape selected the scene also carries resize handles (when `SceneShape.isResizable`) and a link dot on the side the diagram flows towards. Handle reach is capped so the middle of a small box always grabs the box. A figure has no handles or dot, never takes an arrow or a pin, and has no text to edit.

## Selection box

A press on empty canvas that moves past the slop draws `CanvasSession.selectionBox`. The selection is what the box takes (`DiagramScene.items(touchedBy:)`): shapes, notes and figures it overlaps, frames and arrows it covers. Shift adds the earlier selection. It saves nothing.

## Drag and what travels with it

Past the slop the dragged items follow the pointer. `ItemMoves` builds the batch, shared with Align and Distribute:

- A dragged frame moves all it holds; only a sized frame saves a move of its own.
- A note on a moved shape, or on an arrow whose two ends both move, travels by the same offset and keeps its "placed by a person" flag.
- Arrows are never in the batch; they re-route from their shapes.
- Dropping with no net travel saves nothing.

## Pinning unplaced items

A diagram with no saved positions is laid out automatically; one saved position switches the scene to placing only the unplaced items. So every batch a person makes, except a whole-diagram Tidy Up, also carries pins (`UnplacedPins`): a move for every unplaced shape, note and figure to where it is drawn, saved as not placed by a person. After the first edit nothing moves by itself.

A batch from outside a window, such as the agent's tool, goes through `Diagram.applyingFromOutside(_:measurer:)`. After the batch it pins every unplaced item the batch kept where the scene drew it before, and saves every item the batch added where the new scene draws it, so it lands once. It never touches a saved place or marks anything placed by a person. A first draft into an empty diagram is arranged by the scene, then every place is saved.

## Resizing

`ShapeResize` moves the handle's sides and keeps the opposite ones fixed, within the diagram's limits. The batch is a `.resize`, plus a `.move` when the origin changed or the shape had no saved place.

## Snapping

A drag of shapes or figures snaps to other boxes and to the grid: [snapping.md](snapping.md).

## Connecting

A press on the link dot starts a `ShapeLink`: a line to the pointer and a ring on the target shape. Releasing over a target saves one connector copied from `CanvasSession.linkTemplate` and selects it; anywhere else saves nothing. The edit bar's Connect arms the same link with no button held.

## Undo history

`CanvasHistory` is one per window, never saved. A person's step holds the edits, their reverse from `Diagram.reversing(_:)`, and a `StepName` for the Edit menu. An Outside Change holds the whole diagram before and after. Undo and redo hand out a `CanvasHistory.Change` the caller confirms or rejects; a rejected step goes with every older one on its side. Steps share one time-ordered list and limit, and recording drops the redo side, so an edit step is only undone from its own diagram.

`LiveDiagram` registers one undo-manager step per commit. On a reload the window keeps its history, records an Outside Change if the diagram differs, and registers nothing; [document.md](document.md) has how.

## Rules that must hold

- Preview and commit both come from `CanvasSession.edits(on:)`.
- Every batch a person makes carries the pins for unplaced items; only a whole-diagram Tidy Up clears places instead.
- One commit is one history step and one undo-manager registration; one reload puts back one registration per step on the undo side.
- `LiveDiagram.levelsOfUndo` equals the history's step limit.
- `ScenePainter.linkDotDistance` equals `ShapeLink.dotDistance` times `CanvasScrollView.clickSlop`, so the dot is hit where it is drawn.
- Selection marks, handles, dot, guides, box and link line never change the scene's bounds, and `ScenePicture` never shows them.
- `CoreBehaviour` knows no zoom: the view divides screen distances by it first.
- While a gesture changes the drawing's bounds, the view holds what stays still on screen (`CanvasHold`), anchored at the press.

## Where the code is

- `CoreBehaviour` (`Shared/Sources`): `Models/Session` (`CanvasSession`, `ItemMoves`, `ShapeResize`, `ShapeLink`), `Models/Scene` (hit-testing, marks, handles, dot, guides), `Models/History` (`CanvasHistory`).
- `CanvasView`: `CanvasScrollView` (pointer, hold). `CanvasRender`: `ScenePainter`. `AppUI`: `LiveDiagram`.

## How it is tested

`CoreBehaviourTests` drive the session and history with sample diagrams. `CanvasViewTests` sends synthetic events to `CanvasScrollView`. `CanvasRenderTests` checks painting by bitmap. `AppUITests` covers `LiveDiagram` commits and undo.

## Known limits

- The canvas does not autoscroll when a drag or selection box reaches the window's edge.
- The selection box takes an ellipse or diamond by its frame, not its outline.
- Escape does not cancel a drag or a link drawn from the dot.
- The pointer does not change shape over a resize handle.
- An item added by an outside change during a drag is not pinned until the next edit.

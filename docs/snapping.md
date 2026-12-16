# Snapping

How a drag of shapes and figures snaps to other boxes and to the grid, and the View menu items that switch each kind on and off.

## How it works

```
CanvasPreferences (AppUI, UserDefaults)    View > Snap to Grid, Snap to Boxes
      |  snapRules, read at each press      (SnapCommand, SnapMenuItem)
      v
LiveDiagram.pointer --> CanvasSession.snapRules --> DragSnap (CoreBehaviour)
                                                     built at the press, used at every step
```

`DragSnap` works on the frame round the shapes and figure cards a drag moves, each axis on its own, afresh at every step, so moving on lets go. What it may snap to is a `SnapRules`: `snapsToBoxes`, and `grid`, a `CanvasGrid` or none. The session takes the rules it holds when the press starts the drag, so a change during a drag applies from the next one. Note-only drags, resizes and the selection box never snap.

**To boxes.** Across, the left, middle and right of the moving frame are matched against the same lines of every shape the drag does not move and that holds none of what it moves; down, top, middle and bottom. On each axis the nearest pair within twice the slop, a distance on screen, puts the two exactly in line. A tie goes to the smaller change from the press, then to an edge over a middle, then to the earlier shape. `DiagramScene.guides` shows one guide per axis in line.

**To the grid.** On an axis with no box line in reach, the moving frame's top-left corner (its left, or its top) goes to the nearest multiple of the grid's step, `CanvasGrid.standard`, 20 scene units: always, not only when near, so a dropped box lands on the grid. Exactly half a step goes away from zero. The step is the same at every zoom, and the grid snaps whether it is shown or hidden. There is no guide for it. A grid whose step is not a positive number leaves the travel as it is.

**Both and neither.** With both on, a box line in reach wins its axis and shows its guide; the other axis goes to the grid. With both off, the drag follows the pointer exactly.

## The menu

View > Snap to Grid and Snap to Boxes come after Show Grid, in the grid's section, from `ViewMenuEntry.all`. Each is a checkmark item, a SwiftUI `Toggle` drawn by `SnapMenuItem`, with no shortcut; titles and settings come from `SnapCommand`, dimmed only with no settings. `CanvasPreferences` holds both settings for the whole app, on until turned off, in the defaults it is given, under `SnapsToGrid` and `SnapsToBoxes`; never in the diagram file. The scene hands it to every window, and each window's `LiveDiagram`, which hands `snapRules` to the session at each press. A `LiveDiagram` with no settings, and a bare `CanvasSession`, snap to boxes only.

## Rules that must hold

- `CoreBehaviour` knows no zoom and no settings: it gets `SnapRules` as a plain value.
- The grid snap uses the grid's step, never the spacing of the dots shown at a zoom.
- A box line in reach beats the grid, on its axis only.

## Where the code is

- `Shared/Sources/CoreBehaviour/Models/Session`: `SnapRules`, `DragSnap`, `CanvasSession`.
- `App/AppModules/Sources/AppUI`: `Models/Preferences` (`CanvasPreferences`), `Models/Snapping` (`SnapCommand`), `Views/Snapping` (`SnapMenuItem`), `Models/Live` (`LiveDiagram`).

## How it is tested

`CanvasSessionSnappingTests` and `CanvasSessionSnapGuideTests` (CoreBehaviourTests) cover snapping to boxes. `CanvasSessionSnapRulesTests` covers all four switch settings over the same drags: a box line within reach and just past it, negative travel, exactly half a step, a frame off the grid, a box inside a group, notes, a change during a drag and an unusable step. AppUI tests cover `CanvasPreferences` over a `UserDefaults(suiteName:)`, `SnapCommand`, the View menu's order and a `LiveDiagram` dragging with its settings.

## Known limits

- The real View menu's checkmarks are checked only by running the app; the tests check the list and the commands it is built from.

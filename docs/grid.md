# The dotted grid

A quiet dot grid behind the diagram, in every window, that View > Show Grid switches on and off.

## How it works

```
CanvasGrid (CoreBehaviour) --> ScenePainter.showingGrid / paintGrid (CanvasRender)
                                   |-> SceneDrawingView: inside the drawing (paintCanvas)
                                   |-> GridBackdropView: behind the clip view, the room past it
                                   +-> RedrawView and ScenePicture.image: through a redraw
CanvasPreferences (AppUI, UserDefaults) --> DiagramWindow --> DiagramCanvas(grid:)
```

**The grid.** `CanvasGrid` holds the step, 20 scene units (`CanvasGrid.standard`), and the rule for a zoom: dots closer than 10 points on screen show only every 2nd, 4th, 8th dot and so on (`stepsBetweenDots(atZoom:)`, `spacing(atZoom:)`), so coarse dots are always some of the fine ones. Every dot sits at a multiple of the spacing in scene units, a dot at the scene's origin, so a dot keeps its place beside the boxes when the scene's bounds grow up or left.

**Painting.** `ScenePainter.showingGrid(_:)` gives a painter a grid; `paintGrid(across:in:)` paints the dots touching a rectangle, only those touching what is being drawn, each once however many drawn rectangles touch it, in `CanvasPalette.gridDot` (the ink at 24% light, 28% dark). A dot is `gridDotDiameter` (1.75) points across on screen at every zoom. The dots are drawn once at the device's pixels, in strips of 64, 16, 4 and 1 dots (`DotStrips`), and stamped along each run of a row: a full 1,800 by 1,200 window at 2x takes under 1.5 ms at any zoom. `paintCanvas` paints the painter's grid over the canvas colour, clipped to the area, before any item; `paint` never paints it. A painter with no grid paints exactly what it painted before.

**On the canvas.** `CanvasScrollView.grid` is set from `DiagramCanvas(grid:)` and hands the grid to the drawing, which paints dots inside its own opaque bounds. The room past the drawing gets its dots from one view that never scrolls: `GridBackdropView`, the scroll view's own first subview, beneath the clip view and over the whole scroll view, under the window's bars too. It paints the canvas colour and the dots for what the clip view shows, under the drawing as well as past it, in the same scene coordinates as the drawing's dots: it maps its points to the drawing's with `convert`, then adds the area's origin, so the two meet in step at the drawing's edge at every zoom, scroll and content inset. While it shows, the scroll view's own background is off (`drawsBackground`), so the clip view lets it through. The whole backdrop is marked for drawing again on every change to what the clip view shows (a pan, a zoom, each frame of a glide), on a resize or a content inset (`tile`), on a new scene that moves the area's origin (`SceneDrawingView.areaMoved`), on a new grid and on a change of backing scale; AppKit marks it on an appearance change. It takes no click. With no grid the scroll view holds no backdrop and draws its own background, exactly as with no grid at all (`fitBackdrop`).

**Redraw.** The drawing's live painter carries the grid, so a held redraw (`RedrawView`) and both of its pictures (`ScenePicture.image`) show the dots through hold and fade.

**Never in pictures.** `ScenePicture.png` makes its own painter with no grid, so Export as PNG and the agent's picture never show it.

## The switch

View > Show Grid, in a section of its own after the zoom commands, followed by Snap to Grid and Snap to Boxes ([snapping.md](snapping.md)). Both are built in one `CommandGroup(before: .toolbar)` (`ViewCommands`) from one ordered list, `ViewMenuEntry.all`: separate groups at the same place do not keep their order. `GridMenuItem` draws it; its title, shortcut and enabled state come from `GridCommand`: "Show Grid" while hidden, "Hide Grid" while shown, Command-'. `CanvasPreferences` holds the setting for the whole app, on until turned off, in the defaults it is given: the system's `UserDefaults` in the app, under `ShowsGrid`; never in the diagram file. The scene hands it to every window through the environment, so a change shows in all windows at once.

## Where the code is

- `Shared/Sources/CoreBehaviour/Models/Canvas`: `CanvasGrid`.
- `Shared/Sources/CanvasRender`: `ScenePainter+Grid`, `DotStrips`, `CanvasPalette.gridDot`.
- `App/AppModules/Sources/CanvasView/Views/Canvas`: `GridBackdropView`, `CanvasScrollView+Backdrop`, `SceneDrawingView`, `RedrawView`.
- `App/AppModules/Sources/AppUI`: `Models/Preferences` (`CanvasPreferences`), `Models/Grid` (`GridCommand`), `Models/ViewMenu` (`ViewMenuEntry`), `Commands/View` (`ViewCommands`), `Views/Grid` (`GridMenuItem`).

## How it is tested

`CanvasGridTests` (CoreBehaviourTests) check the thinning rule at its boundaries. `ScenePainterGridTests` paint into bitmaps: dot places, thinning at 10% to 400%, size on screen, colours, items over dots, the count for a full window at 10%, the live picture with dots and the PNG without. `CanvasGridTests` (CanvasViewTests) draw the whole scroll view: dots across the drawing's edge, an empty document, content insets, 10%, a scene grown up and left, a redraw held and part way, and no change with the grid off. Their backdrop tests check where the backdrop lies (outside the document, over the whole scroll view, gone with the grid off), that each change above marks the whole of it (`MarkRecordingBackdrop`), that drawing only what was marked after a pan, a zoom, a new area origin or an appearance change gives what drawing it afresh gives, and the dots in step across the drawing's edge at 10%, 25%, 50%, 100% and 400%, with and without a top inset. `ViewMenuEntryTests` check the View menu's order. AppUI tests cover `GridCommand`, `CanvasPreferences` over a `UserDefaults(suiteName:)` removed after each test, and the exported PNG; an AgentMCP test covers the agent's picture.

## Known limits

- The whole backdrop is painted again on every pan and zoom frame.
- The tests draw the scroll view whole or call the backdrop's painting directly; whether the backdrop and the drawing stay in step on screen during a live pan is checked only by running the app.
- The real View menu's order is checked only by reading the running app's menu; the tests check the list it is built from.

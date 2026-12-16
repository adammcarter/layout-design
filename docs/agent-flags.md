# Agent flags

While an agent works on a diagram, the canvas marks the items it is working on with its flag: an outline in its colour round each item, and a tab with its name.

## How it works

```
AgentRoster.flags --> DiagramCanvas(flags:) --> SceneDrawingView.flags --> FlagMotion
                                                       |
                                     FlagsView (topmost) paints the flags as drawn now
```

**Where a flag sits** (`AgentRoster.flags`; CanvasRender's `AgentFlag`, `FlagLayout`): while an agent's activity stands, its outline circles each item it names here (an arrow: its ends), its name on a tab atop the topmost, then leftmost. A second agent's outline on the same item sits just outside the first, the tabs abreast. Colours, by connection, freed first: purple, orange, pink, green, teal. A flag hides the change ring under it, takes no clicks, is never saved and is never in a tool's picture.

**How a flag moves** (`FlagMotion`, pure sums with no clock): it fades in over 0.2 s, glides to new items over 0.3 s with its tab riding its outline, and fades out over 0.5 s where it is. A new target starts from where the flag is drawn, so nothing jumps. When the scene changes under a flag, an outline round an item that left fades out where it was over 0.5 s, one round an item that arrived fades in over 0.2 s, and the tab glides to its new item. A leaving flag is painted beneath the others. With Reduce Motion a flag only fades.

**What draws it.** `FlagsView`, the drawing's topmost subview, paints the flags over the drawing, over the items a change is taking away (`LeavingItemsView`) and over a redraw (`RedrawView`). The drawing beneath paints the scene without them (`paintCanvas(paintsFlags: false)`) but still hides the change rings under them. `FlagsView` grows past the drawing to cover any flag standing outside it, and is drawn again only where a flag was or is, on a zoom and on a change of light or dark. `CanvasScrollView+Flags` runs a display link (`MotionLink`) only while a flag moves; a still flag costs no frames.

## Where the code is

- `AppUI`: `AgentRoster` (flags, colours, owners).
- `CanvasView`: `SceneDrawingView+Flags`, `FlagsView`, `CanvasScrollView+Flags`.
- `CanvasRender`: `AgentFlag`, `FlagLayout`, `DrawnFlag`, `FlagMotion`, `ScenePainter+Flags`.

## How it is tested

`FlagLayoutTests`, `FlagMotionTests` and `FlagMotionSceneTests` pin where flags sit and how they move, with injected time; `ScenePainter*FlagsTests` the pixels; `CanvasFlagsMotionTests` the display link; `CanvasFlagsOverSubviewsTests` the flags over leaving items and a redraw, in the composed view; `AgentRoster*Tests` flags, colours and owners.

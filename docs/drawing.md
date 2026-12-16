# Drawing

The shared engine turns a diagram into a `DiagramScene`, plain numbers for every item; `CanvasRender` paints that scene with Core Graphics, for window and PNG alike.

## How it works

```
Diagram --> DiagramScene(diagram:measurer:) --> ScenePainter --> SceneDrawingView (window)
             CoreBehaviour        ^               CanvasRender  +-> ScenePicture (PNG)
                                  |
                        TextMeasuring (CoreTextMeasurer)
```

**Diagram to scene.** `DiagramScene` holds `shapes` (frames first, outer before inner, then the rest in diagram order), `connectors`, `notes` and `figures` in diagram order, and `bounds`. Each part carries exact frames:

- `SceneShape`: frame, form, corner radius, fill and outline as drawn, whether it has an opaque base, its `SceneIcon`, `SceneText`s and `SceneBadge`.
- `SceneConnector`: its route's `points` from one shape's outline to the other's, its line as drawn, a `SceneHead` per end that has one, a `SceneLabel` pill and a badge.
- `SceneNote`: the card's frame, one `SceneText` per line, and a `ScenePin` from the card to its item.
- `SceneFigure`: the card's frame, its `pictureFrame` at the figure's size, and its title, when it has one, as one `SceneText` the painter cuts to fit.

Where each item goes is the layout's job ([layout.md](layout.md)). The scene carries the window's marks (rings, handles, guides, text editor and the like), which never change `bounds`.

**Sizes.** A shape with no saved size fits its text by its form's rule. An unsized rectangle, ellipse or diamond wraps a title wider than 136 points (104 beside a rectangle's icon) onto two lines, the last ellipsized if cut, sized as for a title that fills that room plus a line, so a rectangle whose title wraps is 160 wide and none is wider because of its title. A saved size keeps one cut line. An edited wrapped title shows whole on line one. An unsized frame wraps what it holds. A figure's card is its size padded, plus a title strip; nothing is measured. Every size and gap is in `ShapeMetrics`, `ConnectorMetrics`, `NoteMetrics` and `FigureMetrics`.

**Connectors.** A line that meets an ellipse or diamond off the middle of a side carries on to the outline. A zero-length line has no heads. Label and subtitle stack in one pill centred on the route's label point, cut to a maximum width; a badge sits just after the pill, or on the label point when there is no label.

**Note cards.** A card has a fixed width and is as tall as its lines. Words stay whole unless wider than the card; a newline starts a line, runs of spaces count as one, trailing blank lines are dropped. The pin runs between the nearest sides of card and item, ending on the item's outline (a connector's label, or where it would sit); a card over its item has no pin.

**Drawing rules.** `DrawingRules` holds the only places where what is drawn differs from what is stored:

1. An icon takes the stored outline colour at full opacity.
2. A shape or connector with a badge is outlined in the badge's colour, at a minimum width.
3. A crossed-out item is dashed and its title or label struck through.

**Painting.** `ScenePainter.paint(_:in:)` paints in this order:

| Order | What |
|---|---|
| 1 | Frames |
| 2 | Connector lines and heads |
| 3 | Every other shape |
| 4 | Connector label pills and badges |
| 5 | Figure cards and their pictures |
| 6 | Note pins, then note cards |
| 7 | Change rings |
| 8 | Marks |

A label pill and a frame title capsule are the canvas colour with no outline. A note card is paper with a soft shadow and no outline. A figure card is the canvas colour with a hairline, no shadow. Given `looks` (from `CanvasMotion`), an item is painted at its `ItemLook`: opacity (0 leaves it out), scale about its centre, and for a connector the part of its route drawn, its end head riding the cut's tip, and its label's opacity. `paintLeaving` paints only items with a look. Given `changing` (`ChangingLooks`), an altered item is painted from both scenes, never rerouted: old at 1 − p plus new at p in one plus-lighter layer. An item's layers reach only as far as it paints (`layerArea`), shadows and mitres included. `paintCanvas` paints frames being taken away among the scene's own (`FramesLeaving`). `drawing(only:)` paints only items whose `paintedArea` touches the rectangles AppKit draws. A change ring is a 1.5-point grey line 5.5 points clear of the outline on screen.

**Icons.** `SymbolImages` (main actor) makes each image once per `SymbolKey` through a `SymbolMaking`; `keepingSymbols(of:in:)` hands the painter a read-only `SymbolImageSet` for the scenes it paints. It keeps 128, dropping the least lately asked. Canvas views share `SymbolImages.shared`; pictures make icons afresh.

**Figure pictures.** Pictures come from outside, by figure id: `FigurePicture` is `.drawn(pdf)` (one PDF page), `.failed(message)` or `.pending`; a figure with none is pending. `paint`, `paintCanvas` and both `ScenePicture.png` take them as `pictures`. A page is fitted and centred as vectors; a message is wrapped and centred. `.drawn` keeps its parsed page, never parsing again, so `FigurePicture` is not `Sendable`.

**Pictures.** `ScenePicture.png(of:appearance:scale:)` paints the whole scene on the canvas colour with a 40-point margin (`CanvasArea.margin`), with no marks. `png(of:around:appearance:scale:)` paints the rectangle round the items with the ids (`selectionBounds`), grown by the margin; ids naming nothing give no picture. Appearance and scale are the caller's. `image(of:in:scale:painter:)` paints any rectangle of the canvas, marks included; `png` uses it. `pixelSize(ofPNG:)` reads a PNG's size.
## Colours, light and dark

`CanvasAppearance` is `.light` or `.dark`. `SceneDrawingView` picks it from the view's effective appearance.

- A colour the diagram stores is drawn exactly as stored, in both appearances.
- A colour not stored stays unset in the scene; the painter uses the app's own from `CanvasPalette`.
- `CanvasPalette` is a fixed copy of the system colours, so a picture looks the same on every Mac.
## Text measuring

The engine never sees a font: it asks `TextMeasuring.size(of:role:)` for one line's size by `TextRole`; `lines(of:role:width:maximumCount:)`, built on it by default, breaks a box title into lines. Note lines are found by measuring one line at a time.

`CoreTextMeasurer` and the painter share one font table, `TextStyle`, so measured and drawn sizes agree; text colour comes by role from `CanvasPalette.textColor(for:)`. 
## Rules a change must not break

- `ScenePainter` is the only painting path; the window and pictures must not diverge.
- The scene holds plain numbers only. No font, text colour or app colour is stored in it.
- The paint order above holds: labels over shapes, notes over everything but the marks.
- A colour that is not stored is never written into the diagram.

## Where the code is

- `Shared/Sources/CoreBehaviour/Models/Scene`: `DiagramScene` and the `Scene*` types, `TextMeasuring`, `TextRole`.
- `Shared/Sources/CoreBehaviour/Models/Metrics`: `ShapeMetrics`, `ConnectorMetrics`, `NoteMetrics`, `FigureMetrics`, `DrawingRules`.
- `Shared/Sources/CanvasRender`: `ScenePainter` and its extensions, `SymbolImages`, `ChangingLooks`, `ScenePicture`, `FigurePicture`, `CanvasMotion`, `TimingCurve`, `MotionQueue`, `CanvasPalette`, `CanvasAppearance`, `CoreTextMeasurer`, `TextStyle`.
- `App/AppModules/Sources/CanvasView`: `DiagramCanvas` (the SwiftUI view, handed the `pictures`) and `SceneDrawingView`, the AppKit view that paints.
## How it is tested

Scene tests in `CoreBehaviourTests` use `FixedWidthMeasurer` and check frames as numbers. `CanvasRenderTests` paint scenes into bitmaps and check what lands where, and cover `ScenePicture`, `CanvasMotion`, `MotionQueue` and `CoreTextMeasurer`.

## Known limits

- A shape's `detail` text is not drawn.
- Colours do not follow the system's Increase Contrast setting, because `CanvasPalette` is fixed.

# Changes from outside

A diagram changes from outside when an agent writes the file, another app saves it, or the person chooses Revert or Restore.
## How it works

```
reload --> LiveDiagram.outsideChange --+
                                      +--> DiagramCanvas(scene:, outsideChange:) --> CanvasScrollView.show
live.scene ---------------------------+         one update, scene before still drawn
```

`LiveDiagram` publishes every reload whose diagram differs from the one shown as an `OutsideChange`: a number, the `DiagramDifference`, the shapes, notes and figures it added (`items`), and what arrives with them (`arriving`). Not during a drag, an arrow or a text edit, nor for an equal reload, the person's own edits, undo, redo or the first load.

`DiagramViewerContent` hands `DiagramCanvas` the window's scene and its last change together. It plays each change number once (`CanvasScrollView+Landing`); the same number again redraws.

**Playing a change.** The canvas shows the change's scene, then builds a `CanvasMotion` from both scenes, the difference and the arriving items. A change is one transition on one clock in seconds, moved by a display link (`CanvasScrollView+Arriving`): removals, alterations and additions all start at 0 s, each eased in its own sums (`TimingCurve`), the motion as long as its longest track. Only an added arrow waits for its boxes, and removed shapes, notes and cards for removed arrows. Removed arrows pull back into their start over 0.15 s, their labels and pinned notes fading with them; removed shapes, notes and cards shrink to 92% as they fade over 0.2 s, easing in, from 0.15 s when any arrow pulled back. Altered items, drawn as the same kind in both scenes, cross-fade in place over 0.25 s, easing in and out; routes are never solved again. A change mark comes up round each shape, note or card whose text or style changed, in by 0.12 s, gone by 0.8 s. Added shapes, notes and cards grow from 92% as they fade in over 0.25 s, easing out; each added arrow draws itself start to end over 0.3 s, easing in and out, once they are 60% through, or from 0 s when none grow (`DrawingArrows`); its label and badge fade in over the next 0.15 s, and a note pinned to it arrives once its line is whole. Nothing to move shows at once.

**A redraw.** A difference listing more than 20 items (`CanvasMotion.isRedraw`) plays as one fade between two pictures (`CanvasScrollView+Redrawing`, `RedrawView`). Held, it paints the scene before live over the scene after. As it starts it makes, once, a picture of each scene (`ScenePicture.image`) of the view plus 32 points, on the screen's pixel grid; each frame draws the opaque before picture, then the after one over it at p, over 0.35 s, easing in and out. From its end the drawing paints the scene after live. Past 24 million pixels, the scene after shows at once. A scroll, zoom, resize, or change of pixels or appearance ends it on the scene after.

**The view's adjustment comes first** (`CanvasScrollView+Revealing`): one 0.3 s glide, the motion held at 0 s. A view following as it opened, or fitted, shows the new scene where the old one was, then glides to where the rule puts it, still following. When no added item is even partly in view there, it glides to them instead, never zooming in (`CanvasReveal`); the view becomes the person's. A placed view holds still; a pinch or pan ends it.

**Following changes** (`CanvasZoom.followsChanges`, the Agents popover's switch, off to start, in memory; `+FollowingChanges`): a non-redraw change whose added or altered items (`OutsideChange.followed`: shapes, notes, cards, arrow ends; no layout-only moves or removals) are not all wholly in the clear room glides first, unzoomed. One within 3 s of the last joins its burst (`FollowedBurst`). If the whole burst fits, the least pan shows all, with what reveal margin fits (`CanvasReveal(showingTogether:)`); else the newest change whole, centred where too big (`CanvasReveal(showingWhole:)`). What it shows is never counted.

**Changes out of view are counted** (`UnseenChanges`): each item a change rings wholly out of view, until partly in view, removed or changed by the person; `CanvasZoom.showUnseenChanges()` glides to them, zooming out only as needed (`CanvasReveal(showingChanged:)`). Each rings once as it first comes into view, by any route (`CanvasScrollView+UnseenRings`, a `MotionLink`). A Recent Changes line's `CanvasZoom.show(_:)` pans to its items whole, never zooming, unless wholly in view (`CanvasReveal(showingWhole:)`), and rings each once in view, uncounted (`UnseenChanges.ring`).

**One change mark, two states.** The change ring is grey for a change nobody is known to have made, else in the agent's colour with its name tab (`FlagLayout.ringMarks`). As a change lands, `AgentRoster.owners` gives each touched item to the one standing activity (working, or ended under 3 s before) naming it; else, if only one agent stands, to it; else nobody. `OutsideChange.owners` carries it, `UnseenChanges` keeps it until rung, `changeOwners` for Recent Changes. No mark shows under a live flag.
**Reduce Motion** (`CanvasMotion(isReduced:)`): the view is placed at once wherever it would glide; what leaves or arrives only fades, at its own size, arrows whole from 0 s, labels and pinned notes with them; cross-fades, rings and redraws are unchanged.

**The clock starts from a drawn start.** Once `SceneDrawingView` has drawn the 0 s picture, a display link plays it (`MotionLink`): each frame shows the motion at its target time less the first frame's, held to the duration (`MotionClock`). A canvas nobody sees (`isWindowSeen`) gets no frames: a waiting or playing motion ends at once.

**Only what moves is drawn again** (`SceneDrawingView.markForDrawing`, `LeavingItemsView`); a redraw marks nothing beneath it.

**Nothing clips, nothing shifts.** The drawing takes the scene after's size at once. `LeavingItemsView` paints what leaves over the scene after; a removed group frame is painted among its own frames (`FramesLeaving`). An altered item is painted in its own place in the paint order (`ChangingLooks`).

**A second change waits.** A change landing while one plays waits for it, then plays from what is drawn. Later ones fold into it, so an item added then removed is gone. `MotionQueue` holds one playing, one waiting. A scene of the person's own (a click, undo, an edit) shows at once with every item in full and drops what waits.
## Rules

- The canvas acts on a change only when it arrives with its scene, never on a request alone.
- Only `MotionQueue` decides what plays next; `CanvasScrollView` plays what it says.
- `CanvasMotion` answers every look, in seconds, as `MotionLooks`, arriving and leaving kept apart.

## Where the code is

- `AppUI`: `LiveDiagram` (publishing; `RecentChanges`), `DiagramViewerContent` (handing over).
- `CanvasView`: `OutsideChange`, `LandedChange`, `CanvasArrival`, `UnseenChanges`, `MotionLink`, `RedrawPictures`, `ScenePictureMaking`, `CanvasScrollView+Landing`, `+Revealing`, `+FollowingChanges`, `+Unseen`, `+UnseenRings`, `+Arriving`, `+Redrawing`, `LeavingItemsView`, `RedrawView`.
- `CanvasRender`: `CanvasMotion` (with `MotionBeat`, `LeavingItems`, `ChangedItems`, `DrawingArrows`, `Redrawing`), `MotionLooks`, `ChangingLooks`, `TimingCurve`, `MotionClock`, `MotionQueue`.

## How it is tested

`MotionQueueTests`, `OutsideChangeTests`, `MotionClockTests` cover waiting, folding, the clock; `CanvasFollowChangesTests` and `CanvasFollowBurstTests` following. The `Canvas*` tests of `CanvasViewTests` play changes by hand in an unshown window; `CanvasMotion*Tests`, `TimingCurveTests` and `ScenePainter*Tests` pin tracks, easing and pixels; `AgentRosterOwnersTests` ownership.

## Known limits

- A click while a change waits shows it at once, as the person's own scene.
- A moved item cross-fades from where it was; nothing glides.
- At some zooms a redraw's ends differ from live painting at a few glyph-edge pixels.
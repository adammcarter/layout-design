# Layout

Automatic layout places the boxes, groups, arrows, notes and figures that have no saved place. It runs in the shared engine on every scene build.

## How it works

Three passes build a scene:

```
Diagram --> ShapeFrames --> Routing --> RoomSearch --> DiagramScene
            (boxes,         (arrows     (notes with
             groups)         and         no place)
                             labels)
```

**Boxes and groups.** `ShapeFrames` picks one of three cases:

| Diagram | What happens |
|---|---|
| No shape has a place, and no frame that holds shapes has a size of its own (`isArrangeable`) | The whole diagram is arranged by `Arrangement` |
| Some shape has a place | Placed shapes stay put; each shape with no place lands beside a neighbour |
| Nothing placed, but not arrangeable | Shapes are parked in one row from the origin |

With no shape placed, the block from the origin moves straight down, whole, until it keeps `Arrangement.boxGap` from every placed figure's card and free note's card (`DiagramScene+CardClearing`).

`Arrangement` is a layered layout along the diagram's flow (down or right):

1. **Ranks.** Links run from one rank to a later one; in a loop, the fewest possible run against the flow (`FlowOrder`, `RankLayers`). A link passing through a rank keeps a clear place there.
2. **Order.** Ranks are swept into their neighbours' order; the order with fewest crossings wins.
3. **Across the flow.** Link stretches pull their ends into line until the ranks rest or the passes run out (`RankSpreader`).
4. **Gaps.** A label gets room in the gap after its link's first rank (`RankLabel`). Unlinked parts are packed apart (`PartPacker`).

**Groups** are arranged inside out: a group's boxes first, then the group, with their room plus its padding (`ShapeMetrics.framePaddings`), as one box among its neighbours. Each level cannot see the one outside, so three passes follow: `GroupMirror` flips a group's contents, `GroupReorder` tries other orders per line of boxes, and `GroupArranger` arranges again with each group's boxes ordered by their outside links. Each keeps a change only when it crosses fewer times (the mirror also when equal and shorter).

**New boxes beside old** (`DiagramScene+Landing`). A shape with no place lands beside the shape at the other end of its first connector, after or before it along the flow by the connector's direction. If that spot is taken, `RoomSearch` finds the nearest clear one; failing that, the shape goes past the drawing. A new shape never lands on another, nor on a placed figure's card.

Unjoined new shapes land as one block per holder (`LandingBlock`): ⌈√n⌉ columns filled row by row in order, cells sized by the widest and tallest. In a group holding a placed shape (`DiagramScene+GroupLanding`), the first lands past the end of the group's row or column, else the nearest clear spot, where the grown frame covers nothing outside; otherwise past the drawing. Lacking room by the group, they land singly.

**Arrows** (`Routing`). All connectors are routed together:

1. Each link takes the simple route between its two rectangles (`Route(from:to:lane:)`). Links between the same pair get a lane each; a self-link loops round a corner.
2. A route through another rectangle searches a grid for the shortest way round, bends costing extra (`RouteSearch`). A group is open only to links that end on or inside it (`RouteWalls`). Closed groups extend one shared grid (`RouteGrid.adding`).
3. Routes sharing a line are moved apart (`RouteSpreader`).
4. A label stays on its longest stretch when clear, else moves to the cheapest spot on its route (`RouteLabeller`). A label with no room anywhere gives its link a one-corner route. A label across a group's edge or title strip slides to the cheapest clear spot on its route, off lines and a group's note room, if any.

**Figures** (`DiagramScene+Figures`). An unplaced figure is parked like a free note, in a row under everything drawn, placed figures included. Routing ignores figures, like note cards; notes with no place keep off a placed figure's card.

**Notes** (`DiagramScene+NoteRoom`, `RoomSearch`). A note pinned to nothing is parked under everything. A pinned note with no place keeps its default spot just above its item when clear, else takes the cheapest spot beside it. Costs compare in tiers: covering a wall (box, label, badge, frame title, card), then a pin through a wall, then covering a line or border, then crowding, then distance.

## Nothing moves by itself

An item with no saved place is placed again on every build, so the window saves places as soon as the person edits.

- Every edit made in the window saves a place, where it is drawn now, for each shape, note and figure that has none (`UnplacedPins`, `ItemMoves`). One saved place turns "arrange everything" into "land what is new".
- Tidy Up (`CanvasSession+Tidying`) is the only command that moves what the person did not move. With nothing selected it clears every saved place, figures' too, and the diagram is arranged again. With a selection it lays out only those shapes and moves the block to clear room nearby (`TidyPlacement`); figures stay put and are kept clear of, like free notes.

## Rules a change must not break

- Deterministic: no randomness, no step reads a set or dictionary in its own order, every loop has a limit.
- Arranged boxes never overlap and keep `Arrangement.boxGap` apart. A group holds exactly its own boxes.
- Connector paths are never saved; they are worked out on every build.
- A route and its reverse lie on the same line.
- A diagram with no group is arranged exactly as if the group passes did not exist.
- A container that names no box, itself or a loop counts as none, so every box gets a frame and arranging always ends. A note request with numbers that are not finite is not searched.

## Where the code is

- `Shared/Sources/CoreLayout`: `Arrangement`, `Routing`, `Route`, `RoomSearch`. It knows nothing about diagrams. Tuning numbers live in `ArrangementMetrics`, `RouteMetrics` and `RoomMetrics`.
- `Shared/Sources/CoreBehaviour/Models/Scene`: `DiagramScene` and its extensions turn a diagram into calls on CoreLayout.
- `Shared/Sources/CoreBehaviour/Models/Session`: pinning and Tidy Up.

## How it is tested

`Shared/Tests/CoreLayoutTests/Support` holds the judging tools.

- **Frozen samples.** `LayoutSample` and `GroupedSample` hold sizes, links and a frozen reference placement, both flows.
- **Scorers.** `LayoutScore`, `RouteScore` and `GroupScore` count overlaps, cramped labels, crossings, links against the flow, area and length. `LayoutRule` and `GroupRule` pass a placement within set limits of the reference; `NoteRule` judges a note against every spot beside its item.
- **Held-out sets.** Each family has tuned and held-out samples, handled as [building-and-testing.md](building-and-testing.md) says.

## Known limits

- An item inserted deep inside a card or box wider than the search reaches lands on it.
- On grouped diagrams of twenty or more boxes, crossings and labels over lines can exceed the reference; pinned in `ArrangementGroupedSamplesTests` and `RoutingGroupedSamplesTests`.
- Moving routes apart ignores open groups.
- A badge after a label gets no room; group titles are not kept clear of arrows.
- The note search treats a pin as ending on the item's rectangle, not an ellipse's or diamond's outline.
- A new frame's new shapes are not arranged as a group.
- Neither layout nor Tidy Up reads the saved `isPlacedByPerson`.

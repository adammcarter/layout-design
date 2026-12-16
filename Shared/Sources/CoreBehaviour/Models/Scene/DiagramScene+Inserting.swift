import CoreDiagram
import CoreGeometry
import CoreLayout

extension DiagramScene {
  /// Where a new rectangle of the size goes around the point in this scene of the diagram: with its
  /// middle at the point when it covers nothing there and comes no nearer than `Arrangement.boxGap`
  /// to anything it may not cover, else at the spot `RoomSearch` finds nearest that one by its own
  /// measure. What it may not cover is what a note may not (every box that holds nothing, every
  /// label, badge and group's title), every note's card and every figure's card; what it should not
  /// cover is every line and pin and every border of a group. The search looks beside an anchor,
  /// and a point has none, so the anchor stands in: a point the clearance to the left of the spot
  /// it would like, level with its middle. Its pull is part of the search's measure: a spot near it
  /// costs less than one near the liked spot.
  func insertionOrigin(
    for size: Size,
    around centre: Point,
    of diagram: Diagram,
  ) -> Point {
    let clearance = Arrangement.boxGap
    let liked = Point(x: centre.x - size.width / 2, y: centre.y - size.height / 2)
    let request = RoomRequest(
      size: size,
      anchor: Rect(x: liked.x - clearance, y: centre.y, width: 0, height: 0),
      stack: 0,
      preference: RoomPreference(origin: liked, clearance: clearance),
    )
    let search = Self.noteRoom(
      shapes: shapes,
      connectors: connectors,
      holders: Set(diagram.shapes.compactMap(\.container)),
      notes: notes,
      figureCards: figures.map(\.frame),
      cardsAreWalls: true,
    )
    return search.origins(for: [request]).first ?? liked
  }
}

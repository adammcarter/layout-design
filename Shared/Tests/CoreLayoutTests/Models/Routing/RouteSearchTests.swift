import CoreGeometry
import Testing
@testable import CoreLayout

struct RouteSearchTests {
  /// A start, a rectangle beside it, an end whose middle lies on the line along the near edge
  /// of that rectangle's grown frame, and the corners of the way between: a stretch that ends
  /// on that edge, then one bend along it.
  struct Edge {
    let start: Rect
    let blocker: Rect
    let end: Rect
    let corners: [Point]
  }

  private static let edges = [
    Edge(
      start: Rect(x: 0, y: 0, width: 100, height: 40),
      blocker: Rect(x: 300, y: 0, width: 100, height: 40),
      end: Rect(x: 279, y: -200, width: 40, height: 40),
      corners: [Point(x: 100, y: 20), Point(x: 299, y: 20), Point(x: 299, y: -160)],
    ),
    Edge(
      start: Rect(x: 0, y: 0, width: 40, height: 100),
      blocker: Rect(x: 0, y: 300, width: 40, height: 100),
      end: Rect(x: -200, y: 279, width: 40, height: 40),
      corners: [Point(x: 20, y: 100), Point(x: 20, y: 299), Point(x: -160, y: 299)],
    ),
  ]

  @Test(arguments: edges)
  func `a stretch that ends on a rectangle's grown edge is clear, as Rect.intersects says`(
    edge: Edge,
  ) throws {
    let skin = RouteMetrics.skin
    let grown = edge.blocker.insetBy(horizontal: -skin, vertical: -skin)
    let onEdge = edge.corners[1]
    let stretch = Rect(origin: edge.corners[0], size: .zero)
      .union(Rect(origin: onEdge, size: .zero))
    try #require(onEdge.x == grown.minX || onEdge.y == grown.minY)
    try #require(!grown.intersects(stretch))
    let grid = RouteGrid(solids: [edge.start, edge.blocker, edge.end])
    var search = RouteSearch(grid: grid, from: edge.start, to: edge.end)

    let corners = search.corners()

    #expect(corners == edge.corners)
  }
}

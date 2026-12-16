import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// Where Tidy Up puts a tidied selection when no spot keeps the full gaps: the first spot in
/// order that overlaps nothing, else the room search's spot when it overlaps nothing, else the
/// spot in order, the old top-left last, that overlaps least.
struct TidyPlacementFallbackTests {
  /// The total area the rectangle shares with the rectangles.
  static func overlap(
    of rect: Rect,
    with others: [Rect],
  ) -> Double {
    others.reduce(0) { total, other in
      let width = min(rect.maxX, other.maxX) - max(rect.minX, other.minX)
      let height = min(rect.maxY, other.maxY) - max(rect.minY, other.minY)
      return total + max(width, 0) * max(height, 0)
    }
  }

  @Test
  func `the case measured in the app: the row lands clear of the group, its box and the card`(
  ) throws {
    let diagram = try TidyRoomSample.measured()

    let (edits, after) = try TidySample.tidy(selecting: ["a", "b"], in: diagram)

    try #require(!edits.isEmpty)
    let scene = DragSample.scene(of: after)
    let frames = Sample.frames(in: scene)
    let card = try DragSample.card(of: "note-1", in: scene)
    let group = try #require(frames["edge"])
    let gateway = try #require(frames["gateway"])
    for name in ["a", "b"] {
      let frame = try #require(frames[name])
      #expect(!frame.intersects(card), "\(name) at \(frame) over the card at \(card)")
      #expect(!frame.intersects(gateway), "\(name) at \(frame) over the gateway")
      #expect(TidyRoomSample.gap(between: frame, and: group) >= 39.5, "\(name) at \(frame)")
    }
  }

  @Test
  func `with nothing clear the first spot that overlaps nothing is used`() throws {
    let diagram = try TidyRoomSample.crowdedGrid()

    let (_, after) = try TidySample.tidy(selecting: ["a", "b"], in: diagram)

    let frames = Sample.frames(in: DragSample.scene(of: after))
    #expect(
      TidyPlacementTests.isClose(frames["a"]?.origin, Point(x: 145, y: 205)),
      "\(String(describing: frames["a"]))",
    )
    #expect(TidyPlacementTests.isClose(frames["b"]?.origin, Point(x: 285, y: 205)))
  }

  @Test
  func `with every spot overlapping something the one that overlaps least is used`() throws {
    let diagram = try TidyRoomSample.denseGrid()
    let grid = diagram.shapes.filter { shape in
      !["a", "b"].contains(shape.id.rawValue)
    }.compactMap { shape in
      shape.position.map { position in
        Rect(origin: position.point, size: Size(width: 100, height: 40))
      }
    }
    let spots = [
      Point(x: 145, y: 205), Point(x: 200, y: 205), Point(x: 90, y: 205),
      Point(x: 145, y: 200), Point(x: 145, y: 210), Point(x: 200, y: 200),
      Point(x: 90, y: 200), Point(x: 200, y: 210), Point(x: 90, y: 210),
    ]
    let least = spots.map { spot in
      Self.overlap(of: Rect(origin: spot, size: Size(width: 240, height: 40)), with: grid)
    }.min() ?? 0

    let (_, after) = try TidySample.tidy(selecting: ["a", "b"], in: diagram)

    let frames = Sample.frames(in: DragSample.scene(of: after))
    let first = try #require(frames["a"])
    let block = Rect(origin: first.origin, size: Size(width: 240, height: 40))
    #expect(Self.overlap(of: block, with: grid) == least)
    #expect(least < Self.overlap(of: Rect(x: 200, y: 200, width: 240, height: 40), with: grid))
    #expect(TidyPlacementTests.isClose(first.origin, Point(x: 145, y: 210)), "a at \(first)")
  }
}

import CoreGeometry
import Testing
@testable import CoreLayout

struct RouteGridTests {
  /// A rectangle with room on every side, and one far off that no added frame faces.
  private static let solids = [
    Rect(x: 0, y: 0, width: 100, height: 40),
    Rect(x: 600, y: 600, width: 100, height: 40),
  ]

  /// Frames added beside the first rectangle: facing a side closer than twice the reach, at
  /// twice the reach and beyond, not facing it, and none.
  private static let added: [[Rect]] = [
    [Rect(x: 110, y: 0, width: 60, height: 40)],
    [Rect(x: -70, y: 0, width: 60, height: 40)],
    [Rect(x: 0, y: 50, width: 100, height: 40)],
    [Rect(x: 0, y: -50, width: 100, height: 40)],
    [Rect(x: 103, y: 0, width: 60, height: 40)],
    [Rect(x: 147, y: 0, width: 60, height: 40)],
    [Rect(x: 148, y: 0, width: 60, height: 40)],
    [Rect(x: 200, y: 0, width: 60, height: 40)],
    [Rect(x: 110, y: 50, width: 60, height: 40)],
    [],
  ]

  @Test(arguments: added)
  func `a grid with frames added lies as one made round all of them`(added: [Rect]) {
    let whole = RouteGrid(solids: Self.solids + added)

    let grown = RouteGrid(solids: Self.solids).adding(added)

    let ends = [Self.solids[1]]
    #expect(grown.lines(reaching: ends).columns == whole.lines(reaching: ends).columns)
    #expect(grown.lines(reaching: ends).rows == whole.lines(reaching: ends).rows)
    for rect in Self.solids + added {
      for heading in RouteHeading.allCases {
        let reach = grown.reach(from: rect, heading: heading)
        #expect(reach == whole.reach(from: rect, heading: heading))
      }
    }
  }
}

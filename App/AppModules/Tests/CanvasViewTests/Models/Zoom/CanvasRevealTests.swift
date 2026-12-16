import CoreGeometry
import CoreGraphics
import Testing
@testable import CanvasView

/// What a window shows of a change from outside that added shapes or notes: nothing while one
/// of them is in view even in part; else the least pan at the zoom it has that brings all of
/// them, with the margin Zoom to Fit leaves, into view; else, when they do not fit, the zoom
/// out that shows them with what was in view, never a zoom in.
@MainActor
struct CanvasRevealTests {
  struct Reveal: CustomTestStringConvertible, Sendable {
    let name: String
    let added: [Rect]
    let visible: Rect
    let zoom: CGFloat
    let area: Rect
    let shownAt: CGFloat

    var testDescription: String {
      name
    }
  }

  /// An 800 by 600 room at 100%.
  private nonisolated static let room = Rect(x: 0, y: 0, width: 800, height: 600)

  /// The margin of 40 is round every added item.
  nonisolated static let pans = [
    Reveal(
      name: "a box off to the right pans right just far enough",
      added: [Rect(x: 1000, y: 100, width: 100, height: 40)],
      visible: room,
      zoom: 1,
      area: Rect(x: 340, y: 0, width: 800, height: 600),
      shownAt: 1,
    ),
    Reveal(
      name: "a box off to the left pans left just far enough",
      added: [Rect(x: -300, y: 100, width: 100, height: 40)],
      visible: room,
      zoom: 1,
      area: Rect(x: -340, y: 0, width: 800, height: 600),
      shownAt: 1,
    ),
    Reveal(
      name: "a box above pans up just far enough",
      added: [Rect(x: 100, y: -200, width: 100, height: 40)],
      visible: room,
      zoom: 1,
      area: Rect(x: 0, y: -240, width: 800, height: 600),
      shownAt: 1,
    ),
    Reveal(
      name: "a box below pans down just far enough",
      added: [Rect(x: 100, y: 700, width: 100, height: 40)],
      visible: room,
      zoom: 1,
      area: Rect(x: 0, y: 180, width: 800, height: 600),
      shownAt: 1,
    ),
    Reveal(
      name: "a box past a corner pans on both axes",
      added: [Rect(x: 1000, y: 700, width: 100, height: 40)],
      visible: room,
      zoom: 1,
      area: Rect(x: 340, y: 180, width: 800, height: 600),
      shownAt: 1,
    ),
    Reveal(
      name: "at 200% the pan is in the scene's units and the zoom stays",
      added: [Rect(x: 500, y: 100, width: 50, height: 20)],
      visible: Rect(x: 0, y: 0, width: 400, height: 300),
      zoom: 2,
      area: Rect(x: 190, y: 0, width: 400, height: 300),
      shownAt: 2,
    ),
    Reveal(
      name: "several added items are all brought into view",
      added: [
        Rect(x: 500, y: 100, width: 100, height: 40),
        Rect(x: 1000, y: 300, width: 100, height: 40),
      ],
      visible: room,
      zoom: 1,
      area: Rect(x: 340, y: 0, width: 800, height: 600),
      shownAt: 1,
    ),
  ]

  nonisolated static let zoomsOut = [
    // The box and its margin, 1080 across, with the room: 3040 by 640.
    Reveal(
      name: "an item too wide for the window zooms out to show it with what was in view",
      added: [Rect(x: 2000, y: 0, width: 1000, height: 100)],
      visible: room,
      zoom: 1,
      area: Rect(x: 0, y: -40, width: 3040, height: 640),
      shownAt: 800.0 / 3040,
    ),
    // 2080 across from one item's margin to the other's.
    Reveal(
      name: "items off both sides zoom out to show both with what was in view",
      added: [
        Rect(x: -600, y: 100, width: 100, height: 40),
        Rect(x: 1300, y: 100, width: 100, height: 40),
      ],
      visible: room,
      zoom: 1,
      area: Rect(x: -640, y: 0, width: 2080, height: 600),
      shownAt: 800.0 / 2080,
    ),
    // At 50% the 800 by 600 room shows 1600 by 1200 of the scene.
    Reveal(
      name: "at 50% it zooms out from 50%",
      added: [Rect(x: 3000, y: 0, width: 2000, height: 100)],
      visible: Rect(x: 0, y: 0, width: 1600, height: 1200),
      zoom: 0.5,
      area: Rect(x: 0, y: -40, width: 5040, height: 1240),
      shownAt: 800.0 / 5040,
    ),
    Reveal(
      name: "an item too big for the smallest zoom stops at 10%",
      added: [Rect(x: 1000, y: 0, width: 20000, height: 100)],
      visible: room,
      zoom: 1,
      area: Rect(x: 0, y: -40, width: 21040, height: 640),
      shownAt: 0.1,
    ),
  ]

  nonisolated static let stays: [(String, [Rect])] = [
    ("nothing added", []),
    ("a box partly in view", [Rect(x: 750, y: 100, width: 100, height: 40)]),
    ("a box in view", [Rect(x: 300, y: 100, width: 100, height: 40)]),
    (
      "boxes each partly in view on two sides",
      [
        Rect(x: 750, y: 100, width: 100, height: 40),
        Rect(x: -50, y: 300, width: 100, height: 40),
      ],
    ),
  ]

  private static func isClose(
    _ value: CGFloat,
    _ expected: CGFloat,
  ) -> Bool {
    abs(value - expected) < 0.0001
  }

  @Test(arguments: pans)
  func `an added item wholly out of view is panned into view at the same zoom`(
    reveal: Reveal,
  ) throws {
    let shown = try #require(CanvasReveal(
      showing: reveal.added,
      from: reveal.visible,
      at: reveal.zoom,
    ))

    #expect(shown.area == reveal.area)
    #expect(shown.zoom == reveal.zoom)
  }

  @Test(arguments: zoomsOut)
  func `added items too big for the window are shown with what was in view, zoomed out`(
    reveal: Reveal,
  ) throws {
    let shown = try #require(CanvasReveal(
      showing: reveal.added,
      from: reveal.visible,
      at: reveal.zoom,
    ))

    #expect(shown.area == reveal.area)
    #expect(Self.isClose(shown.zoom, reveal.shownAt), "\(shown.zoom)")
    #expect(shown.zoom < reveal.zoom)
  }

  @Test(arguments: stays)
  func `nothing moves while every added item is at least partly in view, or none was added`(
    name _: String,
    added: [Rect],
  ) {
    #expect(CanvasReveal(showing: added, from: Self.room, at: 1) == nil)
  }
}

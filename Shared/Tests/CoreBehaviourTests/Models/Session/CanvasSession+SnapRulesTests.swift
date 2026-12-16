import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// What a drag clicks into under each of the four ways snapping can be set: neither, other
/// boxes, the grid, or both, where a box line within reach wins on its axis and the grid takes
/// any axis without one.
struct CanvasSessionSnapRulesTests {
  /// One way snapping can be set.
  enum Mode: CaseIterable, CustomTestStringConvertible {
    case neither
    case boxes
    case grid
    case both

    var rules: SnapRules {
      SnapRules(
        snapsToBoxes: self == .boxes || self == .both,
        grid: self == .grid || self == .both ? .standard : nil,
      )
    }

    var testDescription: String {
      switch self {
      case .neither: "neither"
      case .boxes: "boxes"
      case .grid: "grid"
      case .both: "both"
      }
    }
  }

  /// A travel of `m` from the origin in `offGridPair`, where it lands under each mode, and how
  /// many guides show.
  struct Step: CustomTestStringConvertible {
    let name: String
    let travel: Point
    let landing: [Mode: Point]
    let guides: [Mode: Int]

    var testDescription: String {
      name
    }
  }

  /// A box `m`, 100 by 40, at the origin, and a box `t`, 160 by 130, at (405, 303), off the grid:
  /// its lines across are 405, 485 and 565, down 303, 368 and 433.
  static func offGridPair() throws -> Diagram {
    try SnapSample.diagram([
      SnapSample.box("m", x: 0, y: 0),
      SnapSample.box("t", x: 405, y: 303, width: 160, height: 130),
    ])
  }

  static let steps = [
    Step(
      name: "a line across 4 inside the reach, nothing down",
      travel: Point(x: 409, y: 150),
      landing: [
        .neither: Point(x: 409, y: 150),
        .boxes: Point(x: 405, y: 150),
        .grid: Point(x: 400, y: 160),
        .both: Point(x: 405, y: 160),
      ],
      guides: [.boxes: 1, .both: 1],
    ),
    Step(
      name: "a line across 6.5 off, just past the reach",
      travel: Point(x: 411.5, y: 150),
      landing: [
        .neither: Point(x: 411.5, y: 150),
        .boxes: Point(x: 411.5, y: 150),
        .grid: Point(x: 420, y: 160),
        .both: Point(x: 420, y: 160),
      ],
      guides: [:],
    ),
    Step(
      name: "a line down 4 inside the reach, half a step across",
      travel: Point(x: 150, y: 307),
      landing: [
        .neither: Point(x: 150, y: 307),
        .boxes: Point(x: 150, y: 303),
        .grid: Point(x: 160, y: 300),
        .both: Point(x: 160, y: 303),
      ],
      guides: [.boxes: 1, .both: 1],
    ),
    Step(
      name: "lines within reach on both axes",
      travel: Point(x: 409, y: 307),
      landing: [
        .neither: Point(x: 409, y: 307),
        .boxes: Point(x: 405, y: 303),
        .grid: Point(x: 400, y: 300),
        .both: Point(x: 405, y: 303),
      ],
      guides: [.boxes: 2, .both: 2],
    ),
    Step(
      name: "up and to the left",
      travel: Point(x: -31, y: -49),
      landing: [
        .neither: Point(x: -31, y: -49),
        .boxes: Point(x: -31, y: -49),
        .grid: Point(x: -40, y: -40),
        .both: Point(x: -40, y: -40),
      ],
      guides: [:],
    ),
    Step(
      name: "exactly half a step either way",
      travel: Point(x: 10, y: -10),
      landing: [
        .neither: Point(x: 10, y: -10),
        .boxes: Point(x: 10, y: -10),
        .grid: Point(x: 20, y: -20),
        .both: Point(x: 20, y: -20),
      ],
      guides: [:],
    ),
  ]

  /// A session with the rules that presses the middle of the named shape or note and moves the
  /// pointer by the travel.
  private static func dragged(
    _ name: String,
    by travel: Point,
    rules: SnapRules,
    of diagram: Diagram,
  ) throws -> CanvasSession {
    let scene = DragSample.scene(of: diagram)
    let start = try SnapSample.middle(of: name, in: scene)
    var session = CanvasSession()
    session.snapRules = rules

    session.drag(
      from: start,
      through: [DragSample.point(start, movedBy: travel.x, travel.y)],
      of: diagram,
    )
    return session
  }

  @Test(arguments: Mode.allCases, steps)
  func `a box line in reach wins on its axis, the grid takes the other, off follows the pointer`(
    mode: Mode,
    step: Step,
  ) throws {
    let diagram = try Self.offGridPair()

    let session = try Self.dragged("m", by: step.travel, rules: mode.rules, of: diagram)

    let frame = try SnapSample.shownFrame(of: "m", in: session, of: diagram)
    #expect(frame.origin == step.landing[mode])
    #expect(session.guides.count == step.guides[mode, default: 0])
  }

  @Test(arguments: [Mode.boxes, .both])
  func `a guide reaches the frame where the grid put its other axis`(mode: Mode) throws {
    let diagram = try Self.offGridPair()

    let session = try Self.dragged("m", by: Point(x: 409, y: 150), rules: mode.rules, of: diagram)

    let top = mode == .both ? 160.0 : 150
    #expect(session.guides == [SceneGuide(
      start: Point(x: 405, y: top),
      end: Point(x: 405, y: 433),
    )])
  }

  @Test(arguments: [
    (Point(x: 20, y: 20), Point(x: 20, y: 40)),
    (Point(x: 3, y: -3), Point(x: 20, y: 20)),
    (Point(x: -30, y: -40), Point(x: -20, y: -20)),
  ])
  func `the grid puts the top-left corner of a box off the grid on it, not the travel`(
    travel: Point,
    landing: Point,
  ) throws {
    // `m` starts at (7, 13); the travel takes its corner to (27, 33), (10, 10) and (-23, -27).
    let diagram = try SnapSample.diagram([SnapSample.box("m", x: 7, y: 13)])

    for mode in [Mode.grid, .both] {
      let session = try Self.dragged("m", by: travel, rules: mode.rules, of: diagram)

      let frame = try SnapSample.shownFrame(of: "m", in: session, of: diagram)
      #expect(frame.origin == landing, "\(mode)")
    }
  }

  @Test(arguments: Mode.allCases)
  func `a box dragged inside a group snaps by its own frame, to a sibling or the grid`(
    mode: Mode,
  ) throws {
    // `m` at (107, 113) and `s` at (305, 300) in a sized frame at the origin. Across, the left
    // of `m` lands 2 past the left of `s`; down, nothing is near.
    let diagram = try SnapSample.diagram([
      Sample.shape("g", form: .frame, at: .zero, size: Size(width: 700, height: 400)),
      SnapSample.box("m", x: 107, y: 113, in: "g"),
      SnapSample.box("s", x: 305, y: 300, in: "g"),
    ])
    try #require(DragSample.frame(of: "m", in: DragSample.scene(of: diagram)).origin
      == Point(x: 107, y: 113))
    let landing: [Mode: Point] = [
      .neither: Point(x: 307, y: 163),
      .boxes: Point(x: 305, y: 163),
      .grid: Point(x: 300, y: 160),
      .both: Point(x: 305, y: 160),
    ]

    let session = try Self.dragged("m", by: Point(x: 200, y: 50), rules: mode.rules, of: diagram)

    let frame = try SnapSample.shownFrame(of: "m", in: session, of: diagram)
    #expect(frame.origin == landing[mode])
  }

  @Test
  func `a drag of only notes never lands on the grid`() throws {
    let diagram = try SnapSample.diagram(
      [SnapSample.box("b", x: 300, y: 0)],
      notes: [Sample.note("n", at: Point(x: 0, y: 200))],
    )
    let card = try #require(DragSample.scene(of: diagram).notes.first).frame
    let travel = Point(x: 37, y: 51)

    let session = try Self.dragged("n", by: travel, rules: Mode.both.rules, of: diagram)

    let shown = try #require(DragSample.scene(of: session.shown(diagram)).notes.first).frame
    #expect(shown.origin == DragSample.point(card.origin, movedBy: travel.x, travel.y))
  }

  @Test
  func `rules changed during a drag apply from the next drag`() throws {
    let diagram = try Self.offGridPair()
    let scene = DragSample.scene(of: diagram)
    let start = try SnapSample.middle(of: "m", in: scene)
    var session = CanvasSession()
    session.snapRules = Mode.grid.rules
    session.drag(from: start, through: [], of: diagram)

    session.snapRules = Mode.neither.rules
    session.handle(.moved(to: DragSample.point(start, movedBy: 37, 51)), on: scene, of: diagram)

    #expect(try SnapSample.shownFrame(of: "m", in: session, of: diagram).origin
      == Point(x: 40, y: 60))
  }

  @Test(arguments: [0.0, .infinity, .nan])
  func `a grid with no usable step leaves the travel as it is`(step: Double) throws {
    let diagram = try SnapSample.diagram([SnapSample.box("m", x: 7, y: 13)])
    let rules = SnapRules(snapsToBoxes: false, grid: CanvasGrid(step: step))

    let session = try Self.dragged("m", by: Point(x: 37, y: 51), rules: rules, of: diagram)

    #expect(try SnapSample.shownFrame(of: "m", in: session, of: diagram).origin
      == Point(x: 44, y: 64))
  }
}

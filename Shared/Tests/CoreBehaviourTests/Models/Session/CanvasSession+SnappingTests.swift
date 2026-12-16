import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

struct CanvasSessionSnappingTests {
  typealias Line = SnapSample.Line

  /// How far from lining up the pointer leaves a line, and whether the box clicks into line:
  /// within the reach of 6 (twice the slop of 3) it does, just past it it does not.
  private static let misses: [(miss: Double, snaps: Bool)] = [
    (5, true),
    (-5, true),
    (6, true),
    (-6, true),
    (6.5, false),
    (-6.5, false),
  ]

  @Test(arguments: Line.allCases, Line.allCases)
  func `a line across within the reach of another box's line across clicks into line with it`(
    moving: Line,
    target: Line,
  ) throws {
    let diagram = try SnapSample.pair()
    let aligned = 400 + target.offset(in: 160) - moving.offset(in: 100)

    for (miss, snaps) in Self.misses {
      let session = try SnapSample.dragged(
        "m",
        by: [Point(x: aligned + miss, y: 150)],
        of: diagram,
      )

      let frame = try SnapSample.shownFrame(of: "m", in: session, of: diagram)
      let expected = snaps ? aligned : aligned + miss
      #expect(frame.origin == Point(x: expected, y: 150), "\(miss) off")
    }
  }

  @Test(arguments: Line.allCases, Line.allCases)
  func `a line down within the reach of another box's line down clicks into line with it`(
    moving: Line,
    target: Line,
  ) throws {
    let diagram = try SnapSample.pair()
    let aligned = 300 + target.offset(in: 130) - moving.offset(in: 40)

    for (miss, snaps) in Self.misses {
      let session = try SnapSample.dragged(
        "m",
        by: [Point(x: 150, y: aligned + miss)],
        of: diagram,
      )

      let frame = try SnapSample.shownFrame(of: "m", in: session, of: diagram)
      let expected = snaps ? aligned : aligned + miss
      #expect(frame.origin == Point(x: 150, y: expected), "\(miss) off")
    }
  }

  @Test(arguments: [false, true], [false, true])
  func `each axis snaps on its own`(
    snapsAcross: Bool,
    snapsDown: Bool,
  ) throws {
    let diagram = try SnapSample.pair()
    // 404 is 4 from `t`'s left; 390 is 10 from its left and its middle. 304 is 4 from its
    // top; 290 is 10 from its top.
    let travel = Point(x: snapsAcross ? 404 : 390, y: snapsDown ? 304 : 290)

    let session = try SnapSample.dragged("m", by: [travel], of: diagram)

    let frame = try SnapSample.shownFrame(of: "m", in: session, of: diagram)
    #expect(frame.origin == Point(x: snapsAcross ? 400 : 390, y: snapsDown ? 300 : 290))
  }

  @Test(arguments: [0.25, 4])
  func `the reach is a distance on screen: 5 points snaps and 8 does not, at any zoom`(
    zoom: Double,
  ) throws {
    // Boxes 400 wide, so no other pair of lines is near.
    let diagram = try SnapSample.diagram([
      SnapSample.box("m", x: 0, y: 0, width: 400),
      SnapSample.box("t", x: 1000, y: 1000, width: 400),
    ])

    for (screen, snaps) in [(5.0, true), (8, false)] {
      let gap = screen / zoom
      let session = try SnapSample.dragged(
        "m",
        by: [Point(x: 1000 + gap, y: 500)],
        slop: CanvasSession.slop / zoom,
        of: diagram,
      )

      let frame = try SnapSample.shownFrame(of: "m", in: session, of: diagram)
      #expect(frame.origin.x == (snaps ? 1000 : 1000 + gap), "\(screen) points on screen")
    }
  }

  @Test
  func `moving on past the reach lets go: the box is where the pointer says`() throws {
    let diagram = try SnapSample.pair()
    // At 514 the middle of `m` is 4 past the right of `t`; 20 further nothing is near.
    let snapped = Point(x: 514, y: 150)
    let movedOn = Point(x: 534, y: 150)

    let first = try SnapSample.dragged("m", by: [snapped], of: diagram)
    let both = try SnapSample.dragged("m", by: [snapped, movedOn], of: diagram)

    #expect(try SnapSample.shownFrame(of: "m", in: first, of: diagram).origin.x == 510)
    #expect(try SnapSample.shownFrame(of: "m", in: both, of: diagram).origin == movedOn)
  }

  @Test
  func `the nearest line wins, even over an earlier shape`() throws {
    let diagram = try SnapSample.diagram([
      SnapSample.box("m", x: 0, y: 0),
      SnapSample.box("t1", x: 205, y: 300),
      SnapSample.box("t2", x: 197, y: 600),
    ])

    let session = try SnapSample.dragged("m", by: [Point(x: 200, y: 150)], of: diagram)

    #expect(try SnapSample.shownFrame(of: "m", in: session, of: diagram).origin.x == 197)
  }

  @Test
  func `of two lines equally near, the one that moves the box less from the press wins`(
  ) throws {
    let diagram = try SnapSample.diagram([
      SnapSample.box("m", x: 0, y: 0),
      SnapSample.box("t1", x: 204, y: 300),
      SnapSample.box("t2", x: 196, y: 600),
    ])

    let session = try SnapSample.dragged("m", by: [Point(x: 200, y: 150)], of: diagram)

    #expect(try SnapSample.shownFrame(of: "m", in: session, of: diagram).origin.x == 196)
  }

  @Test
  func `boxes dragged together snap by the frame round them and keep their distances`(
  ) throws {
    let diagram = try SnapSample.diagram([
      SnapSample.box("m1", x: 0, y: 0),
      SnapSample.box("m2", x: 200, y: 100),
      SnapSample.box("t", x: 1000, y: 1000, width: 160, height: 130),
    ])

    // The middle of the frame round both, 150 in, lands 4 past the middle of `t`, 1080;
    // neither box's own lines come within the reach of a line of `t`.
    let session = try SnapSample.dragged(
      "m1",
      by: [Point(x: 934, y: 500)],
      selecting: ["m1", "m2"],
      of: diagram,
    )

    #expect(try SnapSample.shownFrame(of: "m1", in: session, of: diagram).origin
      == Point(x: 930, y: 500))
    #expect(try SnapSample.shownFrame(of: "m2", in: session, of: diagram).origin
      == Point(x: 1130, y: 600))
  }
}

extension CanvasSessionSnappingTests {
  /// Something beside a box `m` at (100, 100), and whether `m` snaps to it.
  enum Neighbour: CaseIterable, CustomTestStringConvertible {
    /// A sized frame at the origin, 600 by 400, holding `m`.
    case sizedHolder
    /// A frame wrapping `m`.
    case wrappingHolder
    /// A box `s` at (300, 300) in the sized frame that holds `m`.
    case sibling
    /// A box `d` at (500, 100), dragged along with `m`.
    case dragged
    /// A note's card placed at (300, 500).
    case note
    /// A sized frame at (300, 400), 300 by 200, holding a box `k` but not `m`.
    case otherFrame

    var testDescription: String {
      switch self {
      case .sizedHolder: "a sized frame holding it"
      case .wrappingHolder: "a frame wrapping it"
      case .sibling: "a sibling in its group"
      case .dragged: "another box dragged with it"
      case .note: "a note"
      case .otherFrame: "a frame it is not in"
      }
    }

    var snaps: Bool {
      self == .sibling || self == .otherFrame
    }

    var selection: [String] {
      self == .dragged ? ["m", "d"] : []
    }

    func diagram() throws -> Diagram {
      switch self {
      case .sizedHolder:
        try SnapSample.diagram([
          Sample.shape("g", form: .frame, at: .zero, size: Size(width: 600, height: 400)),
          SnapSample.box("m", x: 100, y: 100, in: "g"),
        ])
      case .wrappingHolder:
        try SnapSample.diagram([
          Sample.shape("g", form: .frame),
          SnapSample.box("m", x: 100, y: 100, in: "g"),
        ])
      case .sibling:
        try SnapSample.diagram([
          Sample.shape("g", form: .frame, at: .zero, size: Size(width: 700, height: 400)),
          SnapSample.box("m", x: 100, y: 100, in: "g"),
          SnapSample.box("s", x: 300, y: 300, in: "g"),
        ])
      case .dragged:
        try SnapSample.diagram([
          SnapSample.box("m", x: 100, y: 100),
          SnapSample.box("d", x: 500, y: 100),
        ])
      case .note:
        try SnapSample.diagram(
          [SnapSample.box("m", x: 100, y: 100)],
          notes: [Sample.note("n", at: Point(x: 300, y: 500))],
        )
      case .otherFrame:
        try SnapSample.diagram([
          SnapSample.box("m", x: 100, y: 100),
          Sample.shape(
            "o",
            form: .frame,
            at: Point(x: 300, y: 400),
            size: Size(width: 300, height: 200),
          ),
          SnapSample.box("k", x: 450, y: 450, in: "o"),
        ])
      }
    }

    /// The left of the neighbour's frame or card, which the drag takes `m`'s left 4 past.
    func left(in scene: DiagramScene) throws -> Double {
      switch self {
      case .sizedHolder, .wrappingHolder:
        try DragSample.frame(of: "g", in: scene).minX
      case .sibling:
        try DragSample.frame(of: "s", in: scene).minX
      case .dragged:
        // The right of the frame round `m` and `d` comes 4 past the right of `d`.
        try DragSample.frame(of: "d", in: scene).maxX - 500
      case .note:
        try #require(scene.notes.first).frame.minX
      case .otherFrame:
        try DragSample.frame(of: "o", in: scene).minX
      }
    }
  }

  @Test(arguments: Neighbour.allCases)
  func `a box snaps to a sibling and a frame it is not in, not its frame, a dragged box or a note`(
    neighbour: Neighbour,
  ) throws {
    let diagram = try neighbour.diagram()
    let scene = DragSample.scene(of: diagram)
    let left = try neighbour.left(in: scene)
    // Down, `m` goes to 900, far below everything.
    let travel = Point(x: left + 4 - 100, y: 800)

    let session = try SnapSample.dragged(
      "m",
      by: [travel],
      selecting: neighbour.selection,
      of: diagram,
    )

    let frame = try SnapSample.shownFrame(of: "m", in: session, of: diagram)
    #expect(frame.origin == Point(x: neighbour.snaps ? left : left + 4, y: 900))
  }

  @Test
  func `a drag of only notes never snaps`() throws {
    let diagram = try SnapSample.diagram(
      [SnapSample.box("b", x: 300, y: 0)],
      notes: [Sample.note("n", at: Point(x: 0, y: 200))],
    )
    let scene = DragSample.scene(of: diagram)
    let card = try #require(scene.notes.first).frame
    let travel = Point(x: 300 + 4 - card.minX, y: 0)

    let session = try SnapSample.dragged("n", by: [travel], of: diagram)

    let shown = try #require(DragSample.scene(of: session.shown(diagram)).notes.first).frame
    #expect(shown.origin == DragSample.point(card.origin, movedBy: travel.x, travel.y))
  }

  @Test
  func `the drop saves the snapped travel, the last preview, with notes moved by it`() throws {
    let diagram = try SnapSample.pair().applying([
      .addNote(Sample.note("on-m", pinnedTo: "m")),
      .addNote(Sample.note("on-t", pinnedTo: "t")),
    ])
    let scene = DragSample.scene(of: diagram)
    let cards = DragSample.cards(in: scene)
    let start = try DragSample.middle(of: "m", in: scene)
    // The middle of `m` lands 5 past the middle of `t`: snapped, `m` goes to (430, 150).
    let end = DragSample.point(start, movedBy: 435, 150)
    var session = CanvasSession()
    session.drag(from: start, through: [end], of: diagram)
    let preview = session.edits(on: diagram)

    session.handle(.released(point: end), on: scene, of: diagram)

    let saved = session.edits(on: diagram)
    let onM = try #require(cards["on-m"]).origin
    let onT = try #require(cards["on-t"]).origin
    #expect(saved == preview)
    #expect(try saved.contains(DragSample.move("m", to: Point(x: 430, y: 150))))
    #expect(
      try saved.contains(
        .move(
          Sample.identifier("on-m"),
          to: DiagramPosition(
            point: DragSample.point(onM, movedBy: 430, 150),
            isPlacedByPerson: false,
          ),
        ),
      ),
    )
    #expect(
      try saved.contains(
        .move(Sample.identifier("on-t"), to: DiagramPosition(point: onT, isPlacedByPerson: false)),
      ),
    )
  }

  @Test(arguments: [Point.zero, Point(x: 2, y: 0), Point(x: 1, y: -2)], [2.0, 5])
  func `a click, or a move within the slop, does not jump a box out of line with a neighbour`(
    wander: Point,
    outOfLine: Double,
  ) throws {
    let diagram = try SnapSample.diagram([
      SnapSample.box("m", x: 0, y: 0),
      SnapSample.box("t", x: outOfLine, y: 300),
    ])
    let scene = DragSample.scene(of: diagram)
    let start = try DragSample.middle(of: "m", in: scene)
    let end = DragSample.point(start, movedBy: wander.x, wander.y)
    var session = CanvasSession()

    session.drag(from: start, through: wander == .zero ? [] : [end], of: diagram)
    session.handle(.released(point: end), on: scene, of: diagram)

    #expect(session.edits(on: diagram).isEmpty)
    #expect(session.shown(diagram) == diagram)
  }
}

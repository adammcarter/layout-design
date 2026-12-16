import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// The motion of a change says how each item it added is painted at each moment, in seconds,
/// from not painted at the start to as it is at the end: shapes, notes and figures grow from the
/// start scale as they fade in, easing out over the arriving time, and arrows draw themselves
/// once those are 60% in (`CanvasMotionDrawingTests`). The eased values are Core Animation's
/// ease-out and ease-in-ease-out (`TimingCurveTests`).
struct CanvasMotionTests {
  /// How long the added items take to arrive when nothing leaves.
  private static let arriving = 0.25

  /// A scene of the boxes named, a note `n`, a figure `f` and an arrow for each name given.
  private static func scene(
    boxes: [String] = ["a", "b"],
    arrows: [String] = ["c"],
  ) throws -> DiagramScene {
    let shapes = try boxes.map { name in
      try SceneSample.shape(name, frame: Rect(x: 10, y: 10, width: 30, height: 30))
    }
    let connectors = try arrows.map { name in
      try SceneSample.connector(
        name,
        points: [Point(x: 5, y: 55), Point(x: 115, y: 55)],
        line: SceneSample.line(width: 4),
      )
    }
    let note = try SceneSample.note(frame: Rect(x: 104, y: 4, width: 12, height: 12))
    let figure = try SceneFigure(
      id: ItemIdentifier(validating: "f"),
      frame: Rect(x: 10, y: 60, width: 40, height: 40),
      pictureFrame: Rect(x: 14, y: 64, width: 32, height: 32),
      title: nil,
      isSelected: false,
    )
    return DiagramScene(
      shapes: shapes,
      connectors: connectors,
      notes: [note],
      figures: [figure],
      bounds: Rect(x: 0, y: 0, width: 120, height: 120),
    )
  }

  private static func identifiers(_ names: [String]) throws -> Set<ItemIdentifier> {
    try Set(names.map(ItemIdentifier.init(validating:)))
  }

  /// The motion of a change that added the items named to the scene, with no scene before.
  private static func motion(adding names: [String]) throws -> CanvasMotion {
    try CanvasMotion(
      from: nil,
      to: scene(),
      difference: unchanged,
      arriving: identifiers(names),
    )
  }

  /// The difference between two empty diagrams: none.
  private static let unchanged = DiagramDifference(
    from: Diagram(title: "", direction: .down),
    to: Diagram(title: "", direction: .down),
  )

  private static func look(
    of name: String,
    in motion: CanvasMotion,
    at seconds: Double,
  ) throws -> ItemLook? {
    try motion.looks(at: seconds).arriving[ItemIdentifier(validating: name)]
  }

  private static func isClose(
    _ look: ItemLook?,
    _ opacity: Double,
    _ scale: Double,
  ) -> Bool {
    guard let look else {
      return false
    }

    return abs(look.opacity - opacity) < 0.001 && abs(look.scale - scale) < 0.001
  }

  @Test(arguments: [-1, 0, 0.125, 0.25, 2])
  func `a change that added nothing gives no item a look`(seconds: Double) throws {
    let motion = try Self.motion(adding: [])

    #expect(motion.looks(at: seconds).arriving.isEmpty)
    #expect(motion.looks(at: seconds).leaving.isEmpty)
    #expect(motion.duration == 0)
  }

  @Test
  func `the added items take the arriving time, the same as before it moved into the sums`(
  ) throws {
    let motion = try Self.motion(adding: ["b"])

    #expect(CanvasMotion.arrivingTime == 0.25)
    #expect(CanvasMotion.arrivingStartScale == 0.92)
    #expect(CanvasMotion.arrivingCurve == .easeOut)
    #expect(motion.duration == Self.arriving)
  }

  @Test(arguments: [["b"], ["b", "c"], ["a", "b", "c", "n", "f"]])
  func `every added item has a look, and no other item has one`(names: [String]) throws {
    let motion = try Self.motion(adding: names)

    let looks = motion.looks(at: 0.125).arriving

    #expect(try Set(looks.keys) == Self.identifiers(names))
  }

  @Test
  func `with no scene before, an added item is painted as it is with one`() throws {
    let before = try Self.scene(boxes: ["a"], arrows: [])
    let after = try Self.scene()
    let items = try Self.identifiers(["b", "c"])

    let alone = CanvasMotion(from: nil, to: after, difference: Self.unchanged, arriving: items)
    let following = CanvasMotion(
      from: before,
      to: after,
      difference: Self.unchanged,
      arriving: items,
    )

    for name in ["b", "c"] {
      let found = try Self.look(of: name, in: alone, at: 0.125)
      let look = try #require(found, "\(name)")
      #expect(try Self.look(of: name, in: following, at: 0.125) == look, "\(name)")
    }
  }

  /// Moments of the arrival in seconds, with how opaque an added item is then: ease-out at a
  /// quarter of the way at each step.
  private static let moments: [(Double, Double)] = [
    (0, 0),
    (0.0625, 0.37814),
    (0.125, 0.68464),
    (0.1875, 0.90654),
    (0.25, 1),
  ]

  @Test(arguments: moments)
  func `an added box, note or figure grows from the start scale as it fades in, easing out`(
    seconds: Double,
    opacity: Double,
  ) throws {
    let motion = try Self.motion(adding: ["b", "n", "f"])

    for name in ["b", "n", "f"] {
      let look = try Self.look(of: name, in: motion, at: seconds)
      #expect(Self.isClose(look, opacity, 0.92 + 0.08 * opacity), "\(name)")
    }
  }

  /// Moments of the arrival in seconds, with how much of an added arrow is drawn then: none
  /// until the box is 60% in, at 0.15 s, then easing in and out to whole at 0.45 s.
  private static let drawingMoments: [(Double, Double)] = [
    (0, 0),
    (0.125, 0),
    (0.15, 0),
    (0.3, 0.5),
    (0.45, 1),
  ]

  @Test(arguments: drawingMoments)
  func `an added arrow draws itself fully opaque at its own size once the box is 60% in`(
    seconds: Double,
    drawn: Double,
  ) throws {
    let motion = try Self.motion(adding: ["b", "c"])

    let found = try Self.look(of: "c", in: motion, at: seconds)
    let look = try #require(found)

    #expect(Self.isClose(look, drawn > 0 ? 1 : 0, 1))
    #expect(abs(look.drawn - drawn) < 0.001, "\(look)")
    #expect(abs(motion.duration - 0.45) < 0.0001)
  }

  @Test(arguments: [
    (-Double.infinity, false),
    (-1, false),
    (-0.001, false),
    (0.001, true),
    (2, true),
    (Double.infinity, true),
  ] as [(Double, Bool)])
  func `a time below 0 paints as 0 does, and one past the end as the end does`(
    offset: Double,
    isPastEnd: Bool,
  ) throws {
    let motion = try Self.motion(adding: ["b", "c", "n", "f"])
    let held = isPastEnd ? motion.duration : 0

    let looks = motion.looks(at: held + offset)

    #expect(motion.duration > 0)
    #expect(looks == motion.looks(at: held))
  }

  @Test
  func `an added item the scene does not hold grows as it fades in, as a box does`() throws {
    let motion = try Self.motion(adding: ["b", "gone"])

    let look = try Self.look(of: "gone", in: motion, at: 0.125)

    #expect(try look == Self.look(of: "b", in: motion, at: 0.125))
    #expect(Self.isClose(look, 0.68464, 0.97477))
  }

  /// Differences between diagrams: none, a new title, and a new title and direction.
  private static let differences: [DiagramDifference] = [
    unchanged,
    DiagramDifference(
      from: Diagram(title: "Before", direction: .down),
      to: Diagram(title: "After", direction: .down),
    ),
    DiagramDifference(
      from: Diagram(title: "Before", direction: .down),
      to: Diagram(title: "After", direction: .right),
    ),
  ]

  @Test(arguments: differences, [[], ["b"], ["a", "b", "c", "n", "f"]])
  func `a difference that removes nothing leaves the arriving items' looks as they are`(
    difference: DiagramDifference,
    names: [String],
  ) throws {
    let after = try Self.scene()
    let items = try Self.identifiers(names)
    let plain = CanvasMotion(from: nil, to: after, difference: Self.unchanged, arriving: items)

    for before in try [nil, Self.scene(boxes: ["a"], arrows: []), after] {
      let motion = CanvasMotion(from: before, to: after, difference: difference, arriving: items)

      for seconds in [0, 0.125, 0.25] {
        let looks = motion.looks(at: seconds)
        #expect(Set(looks.arriving.keys) == items)
        #expect(looks.leaving.isEmpty)
        #expect(looks == plain.looks(at: seconds))
      }
    }
  }
}

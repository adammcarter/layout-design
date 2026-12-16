import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// What a change removed leaves, painted from the scene before: its arrows pull back into their
/// start over 0.15 s, then its shapes, notes and figures shrink to 92% as they fade over 0.2 s,
/// easing in, then what it added arrives. Each beat is skipped when nothing is in it. The eased
/// values are Core Animation's ease-in (`TimingCurveTests`): at half way 0.31536, so 0.68464
/// is left, and a shape is then at 0.92 + 0.08 × 0.68464 = 0.97477 of its size.
struct CanvasMotionLeavingTests {
  private typealias Sample = MotionSample

  private static func motion(
    removing names: [String],
    adding boxes: [String: Point] = [:],
  ) throws -> CanvasMotion {
    try Sample.motion(
      from: Sample.diagram(),
      to: Sample.diagram(removing: names, adding: boxes),
    )
  }

  private static func leaving(
    _ name: String,
    in motion: CanvasMotion,
    at seconds: Double,
  ) throws -> ItemLook? {
    try motion.looks(at: seconds).leaving[Sample.identifier(name)]
  }

  private static func arriving(
    _ name: String,
    in motion: CanvasMotion,
    at seconds: Double,
  ) throws -> ItemLook? {
    try motion.looks(at: seconds).arriving[Sample.identifier(name)]
  }

  /// Whether the look is a pulled-back arrow's with the part of it left.
  private static func isPulledBack(
    _ look: ItemLook?,
    leaving left: Double,
  ) -> Bool {
    guard let look else {
      return false
    }

    return abs(look.drawn - left) < 0.0001 && abs(look.opacity - left) < 0.0001
      && look.scale == 1
  }

  /// Whether the look is a shrinking item's with the opacity left.
  private static func isShrinking(
    _ look: ItemLook?,
    leaving left: Double,
  ) -> Bool {
    guard let look else {
      return false
    }

    return abs(look.opacity - left) < 0.0001 && abs(look.scale - (0.92 + 0.08 * left)) < 0.0001
      && look.drawn == 1
  }

  /// What a change removes, what leaves with it, what it re-routes, which cross-fades, and how
  /// long the motion lasts.
  struct Removal: Sendable {
    let names: [String]
    let leaving: [String]
    var altered: [String] = []
    let duration: Double
  }

  /// A moment of a motion in seconds: how much is left of what leaves on the arrows' beat and
  /// on the items' beat, and how far what was added has arrived.
  struct Moment: Sendable {
    let seconds: Double
    let arrowLeft: Double
    let itemLeft: Double
    var arrived = 0.0
  }

  @Test(arguments: [
    Removal(names: [], leaving: [], duration: 0),
    Removal(names: ["a--b"], leaving: ["a--b", "note-ab"], altered: ["b--c"], duration: 0.25),
    Removal(names: ["note-free"], leaving: ["note-free"], duration: 0.2),
    Removal(names: ["lone"], leaving: ["lone"], duration: 0.2),
    Removal(names: ["fig"], leaving: ["fig"], duration: 0.2),
    Removal(names: ["b"], leaving: ["b", "a--b", "b--c", "note-ab"], duration: 0.35),
    Removal(
      names: ["a", "b", "c"],
      leaving: ["a", "b", "c", "a--b", "b--c", "note-a", "note-ab"],
      duration: 0.35,
    ),
  ])
  func `every item the change removed leaves, and the motion lasts its beats`(
    removal: Removal,
  ) throws {
    let motion = try Self.motion(removing: removal.names)

    let looks = motion.looks(at: 0)

    #expect(Set(looks.leaving.keys.map(\.rawValue)) == Set(removal.leaving))
    #expect(Set(looks.changing.keys.map(\.rawValue)) == Set(removal.altered))
    #expect(looks.arriving.isEmpty)
    #expect(abs(motion.duration - removal.duration) < 0.000001)
  }

  /// Moments of a change that removed box `a`: its arrow `a--b` and the note pinned to that
  /// arrow leave first, then `a` and the note pinned to it. By the seconds, how much is left of
  /// the arrow (and its note) and of the box (and its note).
  private static let removingA = [
    Moment(seconds: -1, arrowLeft: 1, itemLeft: 1),
    Moment(seconds: 0, arrowLeft: 1, itemLeft: 1),
    Moment(seconds: 0.075, arrowLeft: 0.68464, itemLeft: 1),
    Moment(seconds: 0.15, arrowLeft: 0, itemLeft: 1),
    Moment(seconds: 0.25, arrowLeft: 0, itemLeft: 0.68464),
    Moment(seconds: 0.35, arrowLeft: 0, itemLeft: 0),
    Moment(seconds: 2, arrowLeft: 0, itemLeft: 0),
  ]

  @Test(arguments: removingA)
  func `the arrows pull back first, then the items shrink as they fade`(moment: Moment) throws {
    let motion = try Self.motion(removing: ["a"])
    let seconds = moment.seconds
    let arrowLeft = moment.arrowLeft
    let itemLeft = moment.itemLeft

    #expect(try Self.isPulledBack(
      Self.leaving("a--b", in: motion, at: seconds),
      leaving: arrowLeft,
    ))
    #expect(
      try Self.isShrinking(Self.leaving("note-ab", in: motion, at: seconds), leaving: arrowLeft),
    )
    #expect(try Self.isShrinking(Self.leaving("a", in: motion, at: seconds), leaving: itemLeft))
    #expect(
      try Self.isShrinking(Self.leaving("note-a", in: motion, at: seconds), leaving: itemLeft),
    )
  }

  @Test(arguments: removingA)
  func `an arrow whose both ends leave pulls back on the arrows' beat, its note with it`(
    moment: Moment,
  ) throws {
    let motion = try Self.motion(removing: ["a", "b"])

    #expect(try Self.isPulledBack(
      Self.leaving("a--b", in: motion, at: moment.seconds),
      leaving: moment.arrowLeft,
    ))
    #expect(try Self.isShrinking(
      Self.leaving("note-ab", in: motion, at: moment.seconds),
      leaving: moment.arrowLeft,
    ))
    #expect(try Self.isShrinking(
      Self.leaving("b", in: motion, at: moment.seconds),
      leaving: moment.itemLeft,
    ))
  }

  @Test(arguments: ["b--c", "note-free", "lone", "fig"])
  func `a removed item the scene before never drew does not leave or stretch the motion`(
    name: String,
  ) throws {
    let before = try Sample.diagram()
    let after = try Sample.diagram(removing: [name])
    let drawn = Sample.scene(after)
    try #require(!DiagramDifference(from: before, to: after).isEmpty)

    let motion = CanvasMotion(
      from: drawn,
      to: drawn,
      difference: DiagramDifference(from: before, to: after),
      arriving: [],
    )

    #expect(motion.looks(at: 0).leaving.isEmpty)
    #expect(motion.duration == 0)
  }

  @Test(arguments: [(0, 1), (0.1, 0.68464), (0.2, 0)] as [(Double, Double)])
  func `with no arrow leaving, the items leave from the start`(
    seconds: Double,
    left: Double,
  ) throws {
    let motion = try Self.motion(removing: ["lone"])

    #expect(try Self.isShrinking(Self.leaving("lone", in: motion, at: seconds), leaving: left))
  }

  /// Moments of a change that removed box `b` and added box `new`: by the seconds, how much is
  /// left of the arrow `b--c` and of `b`, and how far `new` has arrived, which it starts to at
  /// once.
  private static let removingAndAdding = [
    Moment(seconds: -1, arrowLeft: 1, itemLeft: 1),
    Moment(seconds: 0, arrowLeft: 1, itemLeft: 1),
    Moment(
      seconds: 0.125,
      arrowLeft: 1 - TimingCurve.easeIn.value(at: 0.125 / 0.15),
      itemLeft: 1,
      arrived: 0.68464,
    ),
    Moment(
      seconds: 0.15,
      arrowLeft: 0,
      itemLeft: 1,
      arrived: TimingCurve.easeOut.value(at: 0.6),
    ),
    Moment(seconds: 0.25, arrowLeft: 0, itemLeft: 0.68464, arrived: 1),
    Moment(seconds: 0.35, arrowLeft: 0, itemLeft: 0, arrived: 1),
    Moment(seconds: 1, arrowLeft: 0, itemLeft: 0, arrived: 1),
  ]

  @Test(arguments: removingAndAdding)
  func `what was added arrives while what was removed leaves`(moment: Moment) throws {
    let motion = try Self.motion(removing: ["b"], adding: ["new": Point(x: 600, y: 300)])
    let seconds = moment.seconds
    let arrowLeft = moment.arrowLeft
    let boxLeft = moment.itemLeft
    let arrived = moment.arrived

    #expect(abs(motion.duration - 0.35) < 0.000001)
    #expect(try Self.isPulledBack(
      Self.leaving("b--c", in: motion, at: seconds),
      leaving: arrowLeft,
    ))
    #expect(try Self.isShrinking(Self.leaving("b", in: motion, at: seconds), leaving: boxLeft))
    let found = try Self.arriving("new", in: motion, at: seconds)
    let look = try #require(found)
    #expect(abs(look.opacity - arrived) < 0.0001)
    #expect(abs(look.scale - (0.92 + 0.08 * arrived)) < 0.0001)
  }

  @Test
  func `one identifier removed from a list and added back neither leaves nor arrives`(
  ) throws {
    let before = try Sample.diagram()
    let after = try Sample.diagram(removing: ["lone"], adding: ["lone": Point(x: 500, y: 500)])
    let difference = DiagramDifference(from: before, to: after)
    try #require(difference.shapes.changed.map(\.after.id.rawValue) == ["lone"])

    let motion = Sample.motion(from: before, to: after)

    #expect(motion.looks(at: 0).leaving.isEmpty)
    #expect(motion.looks(at: 0).arriving.isEmpty)
    #expect(try motion.looks(at: 0).changing == [Sample.identifier("lone"): 0])
    #expect(abs(motion.duration - 0.25) < 0.000001)
  }

  @Test
  func `a shape removed and a note added under its identifier each have a look`(
  ) throws {
    let before = try Sample.diagram()
    let after = try Sample.diagram(removing: ["lone"]).applying([
      .addNote(Sample.note("lone", pinnedTo: nil, at: Point(x: 600, y: 300))),
    ])

    let motion = Sample.motion(from: before, to: after)

    #expect(try Self.isShrinking(Self.leaving("lone", in: motion, at: 0.1), leaving: 0.68464))
    let arriving = try Self.arriving("lone", in: motion, at: 0.1)
    #expect(abs((arriving?.opacity ?? 0) - TimingCurve.easeOut.value(at: 0.4)) < 0.0001)
    #expect(abs(motion.duration - 0.25) < 0.000001)
  }

  @Test
  func `with no scene before, nothing leaves`() throws {
    let motion = try Sample.motion(
      from: Sample.diagram(),
      to: Sample.diagram(removing: ["b"]),
      hasSceneBefore: false,
    )

    #expect(motion.looks(at: 0).leaving.isEmpty)
    #expect(motion.duration == 0)
  }

  @Test(arguments: [(19, false), (20, true)])
  func `a change listing more than the most in beats is redrawn, what it removed fading out`(
    count: Int,
    redraws: Bool,
  ) throws {
    let names = (0 ..< count).map { index in
      "box\(index)"
    }
    let boxes = try names.enumerated().map { index, name in
      try Sample.box(name, at: Point(x: Double(index % 5) * 150, y: Double(index / 5) * 100))
    }
    let keep = try Sample.box("keep", at: Point(x: 0, y: 600))
    let before = try Diagram(
      title: "Many",
      direction: .down,
      shapes: boxes + [keep],
      connectors: [],
      notes: [],
    )
    let after = try Diagram(
      title: "Many",
      direction: .down,
      shapes: [keep, Sample.box("new", at: Point(x: 300, y: 600))],
      connectors: [],
      notes: [],
    )

    let motion = Sample.motion(from: before, to: after)

    #expect(CanvasMotion.mostInBeats == 20)
    #expect(motion.isRedraw == redraws)
    #expect(abs(motion.duration - (redraws ? 0.35 : 0.25)) < 0.000001)
    guard !redraws else {
      #expect(motion.looks(at: 0.1) == MotionLooks(arriving: [:], leaving: [:]))
      #expect(abs((motion.redrawProgress(at: 0.175) ?? 0) - 0.5) < 0.0001)
      return
    }

    #expect(motion.looks(at: 0).leaving.count == count)
    let gone = try Self.leaving("box0", in: motion, at: 0.1)
    let leaving = try #require(gone)
    #expect(abs(leaving.opacity - 0.68464) < 0.0001)
    #expect(abs(leaving.scale - 0.97477) < 0.0001)
    let found = try Self.arriving("new", in: motion, at: 0.125)
    let look = try #require(found)
    #expect(abs(look.opacity - 0.68464) < 0.0001)
    #expect(abs(look.scale - 0.97477) < 0.0001)
  }
}

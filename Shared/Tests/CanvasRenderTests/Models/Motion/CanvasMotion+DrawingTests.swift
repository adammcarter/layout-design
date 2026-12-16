import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// An arrow a change added draws itself from its start to its end over 0.3 s, easing in and out,
/// at full opacity: from the start of the arrive beat when the change adds no shape, note or
/// card, otherwise once the arrive beat is 60% through its time. Its label and badge fade in over
/// the next 0.15 s, easing out, and a note pinned to it arrives as notes do once its line is
/// whole. Ease in and out is 0.12916 a quarter of the way, 0.5 at half way and 0.87084 three
/// quarters of the way; ease-out at half way 0.68464 (`TimingCurveTests`).
struct CanvasMotionDrawingTests {
  private typealias Sample = MotionSample

  /// An addition to the sample, by what it adds, with the arrows that draw, when they start and
  /// when the motion ends.
  struct Addition: Sendable, CustomTestStringConvertible {
    let name: String
    let before: @Sendable () throws -> Diagram
    let after: @Sendable () throws -> Diagram
    let arrows: [String]
    let start: Double
    let duration: Double

    var testDescription: String {
      name
    }
  }

  /// The sample with boxes `p` and `q` below it, which no arrow joins, so an arrow added
  /// between them moves nothing else.
  static func base() throws -> Diagram {
    try Sample.diagram().applying([
      .addShape(Sample.box("p", at: Point(x: 0, y: 500))),
      .addShape(Sample.box("q", at: Point(x: 300, y: 500))),
    ])
  }

  static let additions = [
    Addition(
      name: "an arrow between boxes already there",
      before: {
        try base()
      },
      after: {
        try base().applying([.addConnector(Sample.arrow(from: "p", to: "q"))])
      },
      arrows: ["p--q"],
      start: 0,
      duration: 0.3,
    ),
    Addition(
      name: "many arrows between boxes already there",
      before: {
        try base()
      },
      after: {
        try base().applying([
          .addConnector(Sample.arrow(from: "p", to: "q")),
          .addConnector(Sample.arrow(from: "q", to: "lone")),
          .addConnector(Sample.arrow(from: "p", to: "lone")),
        ])
      },
      arrows: ["p--q", "q--lone", "p--lone"],
      start: 0,
      duration: 0.3,
    ),
    Addition(
      name: "an arrow to one new box",
      before: {
        try Sample.diagram()
      },
      after: {
        try Sample.diagram().applying([
          .addShape(Sample.box("new", at: Point(x: 600, y: 300))),
          .addConnector(Sample.arrow(from: "b", to: "new")),
        ])
      },
      arrows: ["b--new"],
      start: 0.15,
      duration: 0.45,
    ),
    Addition(
      name: "an arrow between two new boxes",
      before: {
        try Sample.diagram()
      },
      after: {
        try Sample.diagram().applying([
          .addShape(Sample.box("one", at: Point(x: 600, y: 300))),
          .addShape(Sample.box("two", at: Point(x: 900, y: 300))),
          .addConnector(Sample.arrow(from: "one", to: "two")),
        ])
      },
      arrows: ["one--two"],
      start: 0.15,
      duration: 0.45,
    ),
  ]

  private static func motion(
    _ addition: Addition,
    hasSceneBefore: Bool = true,
  ) throws -> CanvasMotion {
    try Sample.motion(
      from: addition.before(),
      to: addition.after(),
      hasSceneBefore: hasSceneBefore,
    )
  }

  private static func look(
    of name: String,
    in motion: CanvasMotion,
    at seconds: Double,
  ) throws -> ItemLook? {
    try motion.looks(at: seconds).arriving[Sample.identifier(name)]
  }

  private static func isClose(
    _ value: Double?,
    _ expected: Double,
  ) -> Bool {
    guard let value else {
      return false
    }

    return abs(value - expected) < 0.0001
  }

  @Test
  func `an arrow draws over 0.3 s, easing in and out, from 60% through the arrive beat`() {
    #expect(CanvasMotion.arrowDrawingTime == 0.3)
    #expect(CanvasMotion.arrowDrawingStart == 0.6)
    #expect(CanvasMotion.arrowDrawingCurve == .easeInEaseOut)
    #expect(CanvasMotion.labelArrivingTime == 0.15)
  }

  @Test(
    arguments: additions,
    [(0, 0), (0.25, 0.12916), (0.5, 0.5), (0.75, 0.87084), (1, 1)] as [(Double, Double)],
  )
  func `each added arrow draws itself at full opacity, unpainted until it starts`(
    addition: Addition,
    moment: (share: Double, drawn: Double),
  ) throws {
    let motion = try Self.motion(addition)
    try #require(motion.looks(at: 0).changing.isEmpty)
    let seconds = addition.start + CanvasMotion.arrowDrawingTime * moment.share

    for name in addition.arrows {
      let found = try Self.look(of: name, in: motion, at: seconds)
      let look = try #require(found, "\(name)")
      #expect(Self.isClose(look.drawn, moment.drawn), "\(name) \(look)")
      #expect(look.opacity == (moment.drawn > 0 ? 1 : 0), "\(name)")
      #expect(look.scale == 1, "\(name)")
    }
  }

  @Test(arguments: additions)
  func `an added arrow is undrawn until it starts, and the motion ends when it is whole`(
    addition: Addition,
  ) throws {
    let motion = try Self.motion(addition)

    for name in addition.arrows {
      for seconds in [-1, 0, addition.start - 0.001, addition.start] {
        #expect(try Self.look(of: name, in: motion, at: seconds)?.drawn == 0, "\(name) \(seconds)")
      }
      #expect(try Self.look(of: name, in: motion, at: addition.duration + 1)?.drawn == 1)
    }
    #expect(Self.isClose(motion.duration, addition.duration))
  }

  @Test(arguments: additions)
  func `with no scene before, an added arrow draws as it does with one`(
    addition: Addition,
  ) throws {
    let alone = try Self.motion(addition, hasSceneBefore: false)
    let following = try Self.motion(addition)

    for name in addition.arrows {
      for seconds in [0, addition.start + 0.15, addition.duration] {
        let look = try Self.look(of: name, in: following, at: seconds)
        #expect(try Self.look(of: name, in: alone, at: seconds) == look, "\(name) \(seconds)")
      }
    }
  }

  @Test
  func `an added box grows in as it always has while its arrow waits`() throws {
    let addition = Self.additions[2]
    let motion = try Self.motion(addition)

    let found = try Self.look(of: "new", in: motion, at: 0.125)
    let box = try #require(found)

    #expect(Self.isClose(box.opacity, 0.68464))
    #expect(Self.isClose(box.scale, 0.92 + 0.08 * 0.68464))
    #expect(try Self.look(of: "new", in: motion, at: 0.25)?.opacity == 1)
  }

  /// Moments of a labelled arrow added between boxes already there, with how opaque its label
  /// is then: none while the line draws, then easing out over 0.15 s.
  private static let labelMoments: [(Double, Double)] = [
    (0, 0),
    (0.15, 0),
    (0.3, 0),
    (0.375, 0.68464),
    (0.45, 1),
    (1, 1),
  ]

  @Test(arguments: labelMoments)
  func `an added arrow's label is unseen until its line is whole, then fades in`(
    seconds: Double,
    label: Double,
  ) throws {
    let motion = try Sample.motion(
      from: Self.base(),
      to: Self.base().applying([.addConnector(Sample.arrow(from: "p", to: "q", label: "calls"))]),
    )
    try #require(motion.looks(at: 0).changing.isEmpty)

    let found = try Self.look(of: "p--q", in: motion, at: seconds)
    let look = try #require(found)

    #expect(Self.isClose(look.labelOpacity, label), "\(look)")
    #expect(look.opacity == (seconds > 0 ? 1 : 0))
    #expect(Self.isClose(motion.duration, 0.45))
  }

  /// A labelled arrow from `p` with a note pinned to it, added to `q` or to a new box, with when
  /// its line is whole.
  static let pinned: [(String, Double)] = [
    ("between boxes already there", 0.3),
    ("to a new box", 0.45),
  ]

  private static func pinning(_ name: String) throws -> CanvasMotion {
    let new = name == "to a new box"
    let box = try new ? [DiagramEdit.addShape(Sample.box("new", at: Point(x: 600, y: 500)))] : []
    let end = new ? "new" : "q"
    return try Sample.motion(
      from: Self.base(),
      to: Self.base().applying(box + [
        .addConnector(Sample.arrow(from: "p", to: end, label: "sends")),
        .addNote(Sample.note("note-new", pinnedTo: "p--\(end)", at: Point(x: 150, y: 650))),
      ]),
    )
  }

  @Test(arguments: pinned)
  func `a note pinned to an added arrow arrives as notes do once the line is whole`(
    name: String,
    whole: Double,
  ) throws {
    let motion = try Self.pinning(name)
    let note = "note-new"
    try #require(motion.looks(at: 0).changing.isEmpty)

    let waiting = try Self.look(of: note, in: motion, at: whole)
    let half = try Self.look(of: note, in: motion, at: whole + 0.125)

    #expect(Self.isClose(waiting?.opacity, 0))
    #expect(Self.isClose(waiting?.scale, 0.92))
    #expect(Self.isClose(half?.opacity, 0.68464))
    #expect(Self.isClose(half?.scale, 0.92 + 0.08 * 0.68464))
    #expect(Self.isClose(motion.duration, whole + 0.25))
    #expect(try Self.look(of: note, in: motion, at: motion.duration + 1)?.opacity == 1)
  }

  /// A change that removes a free note, retitles `lone` and adds an arrow from `c` to it, with
  /// a new box too when asked.
  private static func mixed(withBox: Bool) throws -> CanvasMotion {
    let before = try Sample.diagram()
    let found = before.shapes.first { $0.id.rawValue == "lone" }
    var lone = try #require(found)
    lone.title = "Lone v2"
    let box = try withBox ? [DiagramEdit.addShape(Sample.box("new", at: Point(x: 900, y: 0)))] : []
    let after = try before.applying([
      .remove(Sample.identifier("note-free")),
      .changeShape(lone),
      .addConnector(Sample.arrow(from: "c", to: "lone")),
    ] + box)
    return Sample.motion(from: before, to: after)
  }

  @Test(arguments: [(false, 0), (true, 0.15)])
  func `with removals and alterations, an added arrow draws alongside them`(
    withBox: Bool,
    start: Double,
  ) throws {
    let motion = try Self.mixed(withBox: withBox)
    let note = try Sample.identifier("note-free")
    let lone = try Sample.identifier("lone")

    let early = motion.looks(at: 0.1)
    let mid = try Self.look(of: "c--lone", in: motion, at: start + 0.15)
    let whole = try Self.look(of: "c--lone", in: motion, at: start + 0.3)

    #expect(try (Self.look(of: "c--lone", in: motion, at: 0.1)?.drawn ?? 0 > 0) == (start < 0.1))
    #expect(try Self.look(of: "c--lone", in: motion, at: start)?.drawn == 0)
    #expect(Self.isClose(early.leaving[note]?.opacity, 0.68464))
    #expect(Self.isClose(early.changing[lone], TimingCurve.easeInEaseOut.value(at: 0.4)))
    #expect(Self.isClose(mid?.drawn, 0.5))
    #expect(whole?.drawn == 1)
  }

  @Test
  func `an arrow the change altered cross-fades and never draws`() throws {
    let before = try Sample.diagram()
    let found = before.connectors.first { $0.id.rawValue == "b--c" }
    var arrow = try #require(found)
    arrow.label = "returns"
    let motion = try Sample.motion(from: before, to: before.applying([.changeConnector(arrow)]))
    let name = try Sample.identifier("b--c")

    for seconds in [0, 0.125, 0.25, 1] {
      #expect(motion.looks(at: seconds).arriving[name] == nil, "\(seconds)")
    }
    #expect(Self.isClose(motion.looks(at: 0.125).changing[name], 0.5))
  }

  @Test
  func `an arrow removed and added again under its identifier is altered, so it cross-fades`(
  ) throws {
    let before = try Sample.diagram()
    let after = try before.applying([
      .remove(Sample.identifier("b--c")),
      .addConnector(Sample.arrow(from: "b", to: "c", label: "again")),
    ])
    let difference = DiagramDifference(from: before, to: after)
    let name = try Sample.identifier("b--c")
    try #require(difference.connectors.added.isEmpty)
    try #require(difference.connectors.changed.map(\.after.id) == [name])

    let motion = Sample.motion(from: before, to: after)

    #expect(motion.looks(at: 0.125).arriving[name] == nil)
    #expect(Self.isClose(motion.looks(at: 0.125).changing[name], 0.5))
  }
}

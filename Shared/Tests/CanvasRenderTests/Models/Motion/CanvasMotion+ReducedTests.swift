import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// The motion made for Reduce Motion: nothing travels. What leaves fades at its own size and drawn
/// whole, what arrives fades in at its own size, an added arrow whole with its label and pinned
/// notes from 0 s, and the cross-fades and rings are as in the full motion, with the same lengths
/// and curves.
struct CanvasMotionReducedTests {
  private typealias Sample = MotionSample

  /// The moments, in seconds, each test looks at: before, through and past every track.
  static let moments = [0, 0.05, 0.1, 0.15, 0.2, 0.25, 0.3, 0.5, 0.8, 1]

  /// The sample with box `new` added, an arrow `lone--new` labelled "calls" to it and a note
  /// `note-new` pinned to that arrow.
  static func adding() throws -> Diagram {
    try Sample.diagram().applying([
      .addShape(Sample.box("new", at: Point(x: 600, y: 300))),
      .addConnector(Sample.arrow(from: "lone", to: "new", label: "calls")),
      .addNote(Sample.note("note-new", pinnedTo: "lone--new", at: Point(x: 450, y: 400))),
    ])
  }

  private static func reduced(
    removing names: [String],
  ) throws -> CanvasMotion {
    try Sample.motion(
      from: Sample.diagram(),
      to: Sample.diagram(removing: names),
      isReduced: true,
    )
  }

  @Test(arguments: ["lone", "note-free", "fig"])
  func `a removed shape, note or card fades from whole to gone at its own size`(
    name: String,
  ) throws {
    let motion = try Self.reduced(removing: [name])
    let item = try Sample.identifier(name)

    let looks = Self.moments.map { seconds in
      motion.looks(at: seconds).leaving[item]
    }

    #expect(looks.first??.opacity == 1)
    #expect(looks.last??.opacity == 0)
    #expect(looks.allSatisfy { $0?.scale == 1 })
    #expect(zip(looks, looks.dropFirst()).allSatisfy { earlier, later in
      (later?.opacity ?? 0) <= (earlier?.opacity ?? 0)
    })
  }

  @Test
  func `a removed arrow fades drawn whole, its pinned note fading with it`() throws {
    let motion = try Self.reduced(removing: ["a--b"])
    let arrow = try Sample.identifier("a--b")
    let note = try Sample.identifier("note-ab")

    let half = motion.looks(at: 0.075)

    let line = try #require(half.leaving[arrow])
    #expect(line.drawn == 1)
    #expect(line.scale == 1)
    #expect(abs(line.opacity - 0.68464) < 0.0001)
    #expect(half.leaving[note] == ItemLook(opacity: line.opacity, scale: 1))
    #expect(Self.moments.allSatisfy { seconds in
      motion.looks(at: seconds).leaving[arrow]?.drawn == 1
    })
    #expect(motion.looks(at: 1).leaving[arrow]?.opacity == 0)
  }

  @Test
  func `an added box fades in at its own size`() throws {
    let motion = try Sample.motion(from: Sample.diagram(), to: Self.adding(), isReduced: true)
    let box = try Sample.identifier("new")

    let looks = Self.moments.map { seconds in
      motion.looks(at: seconds).arriving[box]
    }

    #expect(looks.allSatisfy { $0?.scale == 1 })
    #expect(looks.first??.opacity == 0)
    #expect(looks.dropFirst().dropLast().allSatisfy { look in
      (look?.opacity ?? 0) > 0
    })
    #expect(try #require(looks[2]).opacity < 1)
    #expect(looks.last??.opacity == 1)
  }

  @Test
  func `an added arrow fades in whole from the start, its label and pinned note with it`(
  ) throws {
    let motion = try Sample.motion(from: Sample.diagram(), to: Self.adding(), isReduced: true)
    let arrow = try Sample.identifier("lone--new")
    let note = try Sample.identifier("note-new")

    let half = motion.looks(at: 0.15)

    #expect(half.arriving[arrow] == ItemLook(opacity: 0.5, scale: 1))
    #expect(half.arriving[note] == ItemLook(opacity: 0.5, scale: 1))
    #expect(motion.looks(at: 0).arriving[arrow] == ItemLook(opacity: 0, scale: 1))
    #expect(motion.looks(at: 0.3).arriving[arrow] == ItemLook(opacity: 1, scale: 1))
    #expect(motion.duration == 0.3)
  }

  /// A change of the sample: its name, the diagram after, and how long it lasts reduced, the
  /// longest of its tracks.
  struct Change: Sendable, CustomTestStringConvertible {
    let name: String
    let after: @Sendable () throws -> Diagram
    let duration: Double

    var testDescription: String {
      name
    }
  }

  static let changes = [
    Change(
      name: "nothing",
      after: {
        try Sample.diagram()
      },
      duration: 0,
    ),
    Change(
      name: "a box removed",
      after: {
        try Sample.diagram(removing: ["lone"])
      },
      duration: 0.2,
    ),
    Change(
      name: "an arrow removed, its neighbour re-routed",
      after: {
        try Sample.diagram(removing: ["a--b"])
      },
      duration: 0.25,
    ),
    Change(
      name: "a box added",
      after: {
        try Sample.diagram(removing: [], adding: ["new": Point(x: 600, y: 300)])
      },
      duration: 0.25,
    ),
    Change(
      name: "a box, an arrow and a note added",
      after: {
        try adding()
      },
      duration: 0.3,
    ),
    Change(
      name: "a box renamed, which rings",
      after: {
        try renaming()
      },
      duration: 0.8,
    ),
  ]

  /// The sample with box `lone` renamed.
  static func renaming() throws -> Diagram {
    try Sample.diagram().applying([
      .changeShape(Sample.box("lone", at: Point(x: 300, y: 200), title: "Lonely")),
    ])
  }

  @Test(arguments: changes)
  func `the reduced motion lasts as long as its longest track`(change: Change) throws {
    let motion = try Sample.motion(from: Sample.diagram(), to: change.after(), isReduced: true)

    #expect(abs(motion.duration - change.duration) < 0.0001)
  }

  @Test
  func `an altered item cross-fades and rings as in the full motion`() throws {
    let before = try Sample.diagram()
    let after = try Self.renaming()
    let full = Sample.motion(from: before, to: after)
    let reduced = Sample.motion(from: before, to: after, isReduced: true)
    try #require(!reduced.ringed.isEmpty)

    let fullLooks = Self.moments.map(full.looks(at:))
    let reducedLooks = Self.moments.map(reduced.looks(at:))

    #expect(reduced.ringed == full.ringed)
    #expect(reduced.duration == full.duration)
    #expect(reducedLooks.map(\.changing) == fullLooks.map(\.changing))
    #expect(reducedLooks.map(\.rings) == fullLooks.map(\.rings))
  }

  @Test
  func `a change too large is redrawn as in the full motion`() throws {
    let before = try Sample.grid(30)
    let after = try Sample.grid(30, titled: "!")
    let full = Sample.motion(from: before, to: after)
    let reduced = Sample.motion(from: before, to: after, isReduced: true)

    #expect(reduced.isRedraw)
    #expect(reduced.duration == full.duration)
    #expect(reduced.redrawProgress(at: 0.1) == full.redrawProgress(at: 0.1))
  }
}

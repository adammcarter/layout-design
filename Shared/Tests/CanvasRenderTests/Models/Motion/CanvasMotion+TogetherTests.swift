import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// A change is one transition: what it removes, what it alters and what it adds all start at
/// 0 s, each on its own track, and the motion lasts as long as the longest. Only what depends on
/// something waits: a removed shape, note or card fades once the removed arrows have pulled back
/// (0.15 s), and an added arrow draws once the added shapes, notes and cards are 60% through
/// their arrival, its label and pinned notes after its line.
struct CanvasMotionTogetherTests {
  private typealias Sample = MotionSample

  private static func eased(
    _ curve: TimingCurve,
    from start: Double,
    lasting length: Double,
    at seconds: Double,
  ) -> Double {
    curve.value(at: min(max((seconds - start) / length, 0), 1))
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

  /// The sample with box `b` removed (and its arrows and the note pinned to `a--b` with it),
  /// `lone` renamed, and box `new` added with an arrow from `c`.
  private static func mixed() throws -> CanvasMotion {
    let before = try Sample.diagram()
    var lone = try #require(before.shapes.first { $0.id.rawValue == "lone" })
    lone.title = "Lone v2"
    let after = try Sample.diagram(removing: ["b"], adding: ["new": Point(x: 600, y: 300)])
      .applying([.changeShape(lone), .addConnector(Sample.arrow(from: "c", to: "new"))])
    return Sample.motion(from: before, to: after)
  }

  @Test(arguments: [0, 0.075, 0.12, 0.15, 0.25, 0.3, 0.35, 0.45, 0.6, 0.8, 2])
  func `removed, altered and added items start together, each on its own track`(
    seconds: Double,
  ) throws {
    let motion = try Self.mixed()
    let arrowsLeft = 1 - Self.eased(.easeIn, from: 0, lasting: 0.15, at: seconds)
    let boxLeft = 1 - Self.eased(.easeIn, from: 0.15, lasting: 0.2, at: seconds)
    let changed = Self.eased(.easeInEaseOut, from: 0, lasting: 0.25, at: seconds)
    let arrived = Self.eased(.easeOut, from: 0, lasting: 0.25, at: seconds)
    let drawn = Self.eased(.easeInEaseOut, from: 0.15, lasting: 0.3, at: seconds)

    let looks = motion.looks(at: seconds)

    #expect(Self.isClose(motion.duration, 0.8))
    for name in ["a--b", "b--c"] {
      let arrow = try #require(looks.leaving[Sample.identifier(name)], "\(name)")
      #expect(Self.isClose(arrow.drawn, arrowsLeft), "\(name) \(arrow)")
    }
    let note = try #require(looks.leaving[Sample.identifier("note-ab")])
    #expect(Self.isClose(note.opacity, arrowsLeft), "\(note)")
    let box = try #require(looks.leaving[Sample.identifier("b")])
    #expect(Self.isClose(box.opacity, boxLeft), "\(box)")
    #expect(try Self.isClose(looks.changing[Sample.identifier("lone")], changed))
    let added = try #require(looks.arriving[Sample.identifier("new")])
    #expect(Self.isClose(added.opacity, arrived), "\(added)")
    let arrow = try #require(looks.arriving[Sample.identifier("c--new")])
    #expect(Self.isClose(arrow.drawn, drawn), "\(arrow)")
    let ring = try #require(looks.rings[Sample.identifier("lone")])
    #expect((ring > 0) == (seconds > 0 && seconds < 0.8), "\(ring)")
  }

  @Test(arguments: [0, 0.1, 0.15, 0.3, 0.45, 1])
  func `an arrow added to a new box draws from its arrival while another arrow pulls back`(
    seconds: Double,
  ) throws {
    let before = try Sample.diagram()
    let after = try before.applying([
      .remove(Sample.identifier("b--c")),
      .addShape(Sample.box("new", at: Point(x: 600, y: 300))),
      .addConnector(Sample.arrow(from: "a", to: "new")),
    ])
    let motion = Sample.motion(from: before, to: after)

    let looks = motion.looks(at: seconds)

    #expect(Self.isClose(motion.duration, 0.45))
    let gone = try #require(looks.leaving[Sample.identifier("b--c")])
    #expect(Self.isClose(gone.drawn, 1 - Self.eased(.easeIn, from: 0, lasting: 0.15, at: seconds)))
    let box = try #require(looks.arriving[Sample.identifier("new")])
    #expect(Self.isClose(box.opacity, Self.eased(.easeOut, from: 0, lasting: 0.25, at: seconds)))
    let arrow = try #require(looks.arriving[Sample.identifier("a--new")])
    let drawn = Self.eased(.easeInEaseOut, from: 0.15, lasting: 0.3, at: seconds)
    #expect(Self.isClose(arrow.drawn, drawn), "\(arrow)")
  }

  /// A group `g` round boxes `m1` and `m2`, with `m2` removed when asked.
  private static func group(removing: Bool) throws -> Diagram {
    var group = try Sample.box("g", at: Point(x: 0, y: 0))
    group.form = .frame
    group.size = nil
    group.position = nil
    let members = try [("m1", Point(x: 0, y: 0)), ("m2", Point(x: 0, y: 150))].map { name, point in
      var box = try Sample.box(name, at: point)
      box.container = group.id
      return box
    }
    return try Diagram(
      title: "Group",
      direction: .down,
      shapes: [group] + (removing ? [members[0]] : members),
      connectors: [],
      notes: [],
    )
  }

  @Test(arguments: [0, 0.1, 0.2, 0.25, 1])
  func `a group's frame changes while a member it lost fades out`(seconds: Double) throws {
    let motion = try Sample.motion(
      from: Self.group(removing: false),
      to: Self.group(removing: true),
    )
    let looks = motion.looks(at: seconds)
    try #require(looks.changing[Sample.identifier("g")] != nil)

    #expect(Self.isClose(motion.duration, 0.25))
    let changed = Self.eased(.easeInEaseOut, from: 0, lasting: 0.25, at: seconds)
    #expect(try Self.isClose(looks.changing[Sample.identifier("g")], changed))
    let member = try #require(looks.leaving[Sample.identifier("m2")])
    #expect(Self.isClose(
      member.opacity,
      1 - Self.eased(.easeIn, from: 0, lasting: 0.2, at: seconds),
    ))
  }
}

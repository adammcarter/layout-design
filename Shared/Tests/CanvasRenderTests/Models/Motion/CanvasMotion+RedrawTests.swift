import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// A change whose difference lists more than `CanvasMotion.mostInBeats` (20) items as added,
/// removed or changed, counting the difference's own shapes, notes, figures and connectors, is
/// redrawn: the whole drawing fades once from a picture of the scene before to one of the scene
/// after over 0.35 s, easing in and out, and no item has a look of its own, so nothing shrinks,
/// grows, pulls back, draws or rings. With 20 or fewer entries the change plays in its beats,
/// every item of a beat at the same moment, however many items the scenes draw differently. Ease
/// in and out is 0.5 at half way; ease-in leaves 0.68464 at half way and ease-out has come
/// 0.68464 (`TimingCurveTests`).
struct CanvasMotionRedrawTests {
  private typealias Sample = MotionSample

  /// A box no change touches.
  private static func keep() throws -> DiagramShape {
    try Sample.box("keep", at: Point(x: 0, y: 3000))
  }

  /// Boxes `add0`, `add1`, … below everything else.
  private static func addedBoxes(_ count: Int) throws -> [DiagramShape] {
    try (0 ..< count).map { index in
      try Sample.box(
        "add\(index)",
        at: Point(x: Double(index % 10) * 150, y: 2000 + Double(index / 10) * 100),
      )
    }
  }

  /// A change that renames the first boxes of a grid, removes the rest and adds new boxes, by how
  /// many of each.
  struct Change: Sendable, CustomTestStringConvertible {
    let renamed: Int
    let removed: Int
    let added: Int

    var listed: Int {
      renamed + removed + added
    }

    var testDescription: String {
      "\(renamed) renamed, \(removed) removed, \(added) added"
    }

    func names(
      _ range: Range<Int>,
      _ stem: String = "box",
    ) -> Set<String> {
      Set(range.map { index in
        "\(stem)\(index)"
      })
    }

    func motion(hasSceneBefore: Bool = true) throws -> CanvasMotion {
      let before = try Sample.grid(renamed + removed, plus: [keep()])
      let renaming = try Sample.grid(renamed, titled: " v2", plus: [keep()])
      let after = try Diagram(
        title: renaming.title,
        direction: renaming.direction,
        shapes: renaming.shapes + CanvasMotionRedrawTests.addedBoxes(added),
        connectors: [],
        notes: [],
      )
      return Sample.motion(from: before, to: after, hasSceneBefore: hasSceneBefore)
    }
  }

  static let changes = [0, 1, 2, 12, 20, 21, 100].flatMap { count in
    [
      Change(renamed: count, removed: 0, added: 0),
      Change(renamed: 0, removed: count, added: 0),
      Change(renamed: 0, removed: 0, added: count),
    ]
  } + [
    Change(renamed: 7, removed: 7, added: 6),
    Change(renamed: 7, removed: 7, added: 7),
  ]

  private static func names(_ keys: some Sequence<ItemIdentifier>) -> Set<String> {
    Set(keys.map(\.rawValue))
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
  func `a change of more than 20 listed items is redrawn over 0.35 s, easing in and out`() {
    #expect(CanvasMotion.mostInBeats == 20)
    #expect(CanvasMotion.redrawingTime == 0.35)
    #expect(CanvasMotion.redrawingCurve == .easeInEaseOut)
  }

  @Test(arguments: changes.filter { $0.listed > 20 })
  func `past the most in beats, the change is redrawn, half way at half time, with no looks`(
    change: Change,
  ) throws {
    let motion = try change.motion()

    let looks = motion.looks(at: 0.175)

    #expect(motion.isRedraw)
    #expect(Self.isClose(motion.duration, 0.35))
    #expect(Self.isClose(motion.redrawProgress(at: 0.175), 0.5))
    #expect(looks == MotionLooks(arriving: [:], leaving: [:]))
  }

  @Test(arguments: changes.filter { $0.listed <= 20 })
  func `up to the most in beats, the change plays in its beats, each item of a beat at once`(
    change: Change,
  ) throws {
    let motion = try change.motion()
    let leaves = change.removed > 0 ? 0.2 : 0
    let changes = change.renamed > 0 ? 0.25 : 0
    let arrives = change.added > 0 ? 0.25 : 0
    let ring = change.renamed > 0 ? 0.8 : 0

    let leaving = motion.looks(at: leaves / 2)
    let changing = motion.looks(at: 0.125)
    let arriving = motion.looks(at: 0.125)

    #expect(!motion.isRedraw)
    #expect(motion.redrawProgress(at: 0.125) == nil)
    #expect(Self.isClose(motion.duration, [leaves, changes, arrives, ring].max() ?? 0))
    #expect(Self.names(leaving.leaving.keys) == change
      .names(change.renamed ..< change.listed - change.added))
    for look in leaving.leaving.values {
      #expect(Self.isClose(look.opacity, 0.68464), "\(look)")
      #expect(Self.isClose(look.scale, 0.92 + 0.08 * 0.68464), "\(look)")
    }
    #expect(Self.names(changing.changing.keys) == change.names(0 ..< change.renamed))
    #expect(Self.names(changing.rings.keys) == change.names(0 ..< change.renamed))
    for (item, value) in changing.changing {
      #expect(Self.isClose(value, 0.5), "\(item)")
      #expect(Self.isClose(changing.rings[item], 1), "\(item)")
    }
    #expect(Self.names(arriving.arriving.keys) == change.names(0 ..< change.added, "add"))
    for look in arriving.arriving.values {
      #expect(Self.isClose(look.opacity, 0.68464), "\(look)")
      #expect(Self.isClose(look.scale, 0.92 + 0.08 * 0.68464), "\(look)")
    }
  }

  @Test(arguments: [-1, 0, 0.0875, 0.175, 0.2625, 0.35, 1])
  func `a redraw is as far along as its curve at the seconds, held at its ends`(
    seconds: Double,
  ) throws {
    let motion = try Change(renamed: 7, removed: 7, added: 7).motion()
    let expected = TimingCurve.easeInEaseOut.value(at: min(max(seconds, 0), 0.35) / 0.35)

    #expect(Self.isClose(motion.redrawProgress(at: seconds), expected))
  }

  @Test(arguments: changes.filter { $0.listed > 20 })
  func `with no scene before, a redraw fades from the bare canvas`(change: Change) throws {
    let motion = try change.motion(hasSceneBefore: false)

    #expect(motion.isRedraw)
    #expect(Self.isClose(motion.duration, 0.35))
    #expect(Self.isClose(motion.redrawProgress(at: 0.175), 0.5))
  }

  @Test
  func `a redraw between scenes drawn the same plays nothing`() throws {
    let before = try Sample.grid(21)
    let after = try Sample.grid(21, titled: " v2")
    let drawn = Sample.scene(after)

    let motion = CanvasMotion(
      from: drawn,
      to: drawn,
      difference: DiagramDifference(from: before, to: after),
      arriving: [],
    )

    #expect(motion.isRedraw)
    #expect(motion.duration == 0)
  }

  @Test
  func `twenty listed items that move more than twenty drawn ones still play in one beat`(
  ) throws {
    let before = try Sample.grid(20, arrows: 28)
    let resizes = try (0 ..< 20).map { index in
      try DiagramEdit.resize(Sample.identifier("box\(index)"), to: Size(width: 140, height: 60))
    }
    let after = try before.applying(resizes)
    try #require(DiagramDifference(from: before, to: after).shapes.changed.count == 20)

    let motion = Sample.motion(from: before, to: after)
    let looks = motion.looks(at: 0.125)

    try #require(looks.changing.count > 20, "\(looks.changing.count)")
    for (item, value) in looks.changing {
      #expect(Self.isClose(value, 0.5), "\(item)")
    }
    #expect(looks.rings.isEmpty)
    #expect(Self.isClose(motion.duration, 0.25))
  }
}

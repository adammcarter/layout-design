import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// An item a change altered, one both scenes draw as the same kind of item but differently,
/// cross-fades from how the scene before drew it to how the scene after draws it over 0.25 s,
/// easing in and out, between what leaves and what arrives; one whose content the change changed
/// also has a ring that comes in over 0.12 s and has gone 0.8 s after the change began. Ease in
/// and out at half way is 0.5; ease-out at half way 0.68464 and ease-in 0.31536
/// (`TimingCurveTests`).
struct CanvasMotionChangingTests {
  private typealias Sample = MotionSample

  private static func shape(
    _ name: String,
    in diagram: Diagram,
  ) throws -> DiagramShape {
    try #require(diagram.shapes.first { $0.id.rawValue == name })
  }

  /// Changes to the sample by what they do, with the items that cross-fade and those that ring.
  struct Edit: Sendable, CustomTestStringConvertible {
    let name: String
    let edit: @Sendable (Diagram) throws -> DiagramEdit
    let changing: Set<String>
    let ringed: Set<String>

    var testDescription: String {
      name
    }
  }

  static let edits = [
    Edit(
      name: "a box retexted",
      edit: { diagram in
        var box = try shape("lone", in: diagram)
        box.title = "Lone v2"
        return .changeShape(box)
      },
      changing: ["lone"],
      ringed: ["lone"],
    ),
    Edit(
      name: "a box recoloured",
      edit: { diagram in
        var box = try shape("lone", in: diagram)
        box.fill = DiagramColor(red: 1, green: 0, blue: 0, opacity: 1)
        return .changeShape(box)
      },
      changing: ["lone"],
      ringed: ["lone"],
    ),
    Edit(
      name: "a box resized, the arrows and the pinned note it moves with it",
      edit: { _ in
        try .resize(Sample.identifier("c"), to: Size(width: 160, height: 60))
      },
      changing: ["c", "b--c", "a--b", "note-ab"],
      ringed: [],
    ),
    Edit(
      name: "a free note retexted",
      edit: { diagram in
        var note = try #require(diagram.notes.first { $0.id.rawValue == "note-free" })
        note.text = "Rewritten"
        return .changeNote(note)
      },
      changing: ["note-free"],
      ringed: ["note-free"],
    ),
    Edit(
      name: "a card's source",
      edit: { diagram in
        var figure = try #require(diagram.figures.first)
        figure.source = "graph TD; a --> c"
        return .changeFigure(figure)
      },
      changing: ["fig"],
      ringed: ["fig"],
    ),
    Edit(
      name: "a card's title",
      edit: { diagram in
        var figure = try #require(diagram.figures.first)
        figure.title = "Flow"
        return .changeFigure(figure)
      },
      changing: ["fig"],
      ringed: ["fig"],
    ),
    Edit(
      name: "an arrow relabelled",
      edit: { diagram in
        var arrow = try #require(diagram.connectors.first { $0.id.rawValue == "a--b" })
        arrow.label = "calls often"
        return .changeConnector(arrow)
      },
      changing: ["a--b"],
      ringed: [],
    ),
  ]

  private static func names(_ keys: Dictionary<ItemIdentifier, Double>.Keys) -> Set<String> {
    Set(keys.map(\.rawValue))
  }

  @Test(arguments: edits)
  func `an altered item cross-fades, and one whose content changed rings`(edit: Edit) throws {
    let before = try Sample.diagram()
    let after = try before.applying([edit.edit(before)])

    let looks = Sample.motion(from: before, to: after).looks(at: 0.125)

    #expect(Self.names(looks.changing.keys) == edit.changing)
    #expect(Self.names(looks.rings.keys) == edit.ringed)
    #expect(looks.arriving.isEmpty)
    #expect(looks.leaving.isEmpty)
    for value in looks.changing.values {
      #expect(abs(value - 0.5) < 0.0001)
    }
  }

  @Test
  func `a change that alters nothing gives nothing a cross-fade or a ring`() throws {
    let diagram = try Sample.diagram()

    let motion = try Sample.motion(from: diagram, to: diagram.applying([.setTitle("Other")]))

    #expect(motion.looks(at: 0).changing.isEmpty)
    #expect(motion.looks(at: 0).rings.isEmpty)
    #expect(motion.duration == 0)
  }

  @Test
  func `with no scene before, nothing cross-fades and nothing rings`() throws {
    let before = try Sample.diagram()
    var box = try Self.shape("lone", in: before)
    box.title = "Lone v2"

    let motion = try Sample.motion(
      from: before,
      to: before.applying([.changeShape(box)]),
      hasSceneBefore: false,
    )

    #expect(motion.looks(at: 0.1).changing.isEmpty)
    #expect(motion.looks(at: 0.1).rings.isEmpty)
    #expect(motion.duration == 0)
  }

  /// A moment of a retexted box's motion: how far it has changed and how opaque its ring is.
  struct Moment: Sendable {
    let seconds: Double
    let changed: Double
    let ring: Double
  }

  @Test(arguments: [
    Moment(seconds: -1, changed: 0, ring: 0),
    Moment(seconds: 0, changed: 0, ring: 0),
    Moment(seconds: 0.06, changed: 0.11879, ring: 0.68464),
    Moment(seconds: 0.12, changed: 0.46555, ring: 1),
    Moment(seconds: 0.125, changed: 0.5, ring: 1),
    Moment(seconds: 0.25, changed: 1, ring: 1),
    Moment(seconds: 0.5, changed: 1, ring: 1),
    Moment(seconds: 0.65, changed: 1, ring: 0.68464),
    Moment(seconds: 0.8, changed: 1, ring: 0),
    Moment(seconds: 2, changed: 1, ring: 0),
  ])
  func `a retexted box cross-fades over 0.25 s, its ring in by 0.12 s and gone by 0.8 s`(
    moment: Moment,
  ) throws {
    let before = try Sample.diagram()
    var box = try Self.shape("lone", in: before)
    box.title = "Lone v2"
    let motion = try Sample.motion(from: before, to: before.applying([.changeShape(box)]))
    let lone = try Sample.identifier("lone")

    let looks = motion.looks(at: moment.seconds)

    #expect(CanvasMotion.changingTime == 0.25)
    #expect(CanvasMotion.changingCurve == .easeInEaseOut)
    #expect(CanvasMotion.ringTime == 0.8)
    #expect(abs(motion.duration - 0.8) < 0.000001)
    let changed = try #require(looks.changing[lone])
    let ring = try #require(looks.rings[lone])
    #expect(abs(changed - moment.changed) < 0.0001, "\(changed)")
    #expect(abs(ring - moment.ring) < 0.0001, "\(ring)")
  }

  @Test
  func `an item that only resized cross-fades with no ring, and the motion is its beat`(
  ) throws {
    let before = try Sample.diagram()

    let motion = try Sample.motion(
      from: before,
      to: before.applying([.resize(Sample.identifier("lone"), to: Size(width: 150, height: 40))]),
    )

    #expect(try motion.looks(at: 0.125).changing == [Sample.identifier("lone"): 0.5])
    #expect(motion.looks(at: 0.125).rings.isEmpty)
    #expect(abs(motion.duration - 0.25) < 0.000001)
  }

  /// A moment of a change that removed box `b`, renamed `lone` and added `new`.
  struct Beat: Sendable {
    let seconds: Double
    let arrowLeft: Double
    let boxLeft: Double
    let changed: Double
    let arrived: Double
  }

  @Test(arguments: [
    Beat(seconds: 0, arrowLeft: 1, boxLeft: 1, changed: 0, arrived: 0),
    Beat(
      seconds: 0.125,
      arrowLeft: 1 - TimingCurve.easeIn.value(at: 0.125 / 0.15),
      boxLeft: 1,
      changed: 0.5,
      arrived: 0.68464,
    ),
    Beat(
      seconds: 0.15,
      arrowLeft: 0,
      boxLeft: 1,
      changed: TimingCurve.easeInEaseOut.value(at: 0.6),
      arrived: TimingCurve.easeOut.value(at: 0.6),
    ),
    Beat(seconds: 0.25, arrowLeft: 0, boxLeft: 0.68464, changed: 1, arrived: 1),
    Beat(seconds: 0.35, arrowLeft: 0, boxLeft: 0, changed: 1, arrived: 1),
    Beat(seconds: 0.8, arrowLeft: 0, boxLeft: 0, changed: 1, arrived: 1),
  ])
  func `what leaves, what was altered and what was added all start together`(
    beat: Beat,
  ) throws {
    let before = try Sample.diagram()
    var box = try Self.shape("lone", in: before)
    box.title = "Lone v2"
    let after = try Sample.diagram(removing: ["b"], adding: ["new": Point(x: 600, y: 300)])
      .applying([.changeShape(box)])
    let motion = Sample.motion(from: before, to: after)

    let looks = motion.looks(at: beat.seconds)

    #expect(abs(motion.duration - 0.8) < 0.000001)
    #expect(Self.names(looks.changing.keys) == ["lone"])
    let arrow = try #require(looks.leaving[Sample.identifier("b--c")])
    let gone = try #require(looks.leaving[Sample.identifier("b")])
    let changed = try #require(looks.changing[Sample.identifier("lone")])
    let added = try #require(looks.arriving[Sample.identifier("new")])
    #expect(abs(arrow.drawn - beat.arrowLeft) < 0.0001)
    #expect(abs(gone.opacity - beat.boxLeft) < 0.0001)
    #expect(abs(changed - beat.changed) < 0.0001)
    #expect(abs(added.opacity - beat.arrived) < 0.0001)
  }

  @Test(arguments: [(19, false), (20, true)])
  func `a change listing more than the most in beats is redrawn, with no ring`(
    count: Int,
    redraws: Bool,
  ) throws {
    let names = (0 ..< count).map { index in
      "box\(index)"
    }
    let boxes = try names.enumerated().map { index, name in
      try Sample.box(name, at: Point(x: Double(index % 5) * 150, y: Double(index / 5) * 100))
    }
    let before = try Diagram(
      title: "Many",
      direction: .down,
      shapes: boxes,
      connectors: [],
      notes: [],
    )
    let after = try Diagram(
      title: "Many",
      direction: .down,
      shapes: names.enumerated().map { index, name in
        try Sample.box(
          name,
          at: Point(x: Double(index % 5) * 150, y: Double(index / 5) * 100),
          title: "\(name) v2",
        )
      } + [Sample.box("new", at: Point(x: 0, y: 900))],
      connectors: [],
      notes: [],
    )

    let motion = Sample.motion(from: before, to: after)

    #expect(CanvasMotion.mostInBeats == 20)
    #expect(motion.isRedraw == redraws)
    #expect(abs(motion.duration - (redraws ? 0.35 : 0.8)) < 0.000001)
    guard !redraws else {
      #expect(motion.looks(at: 0.1) == MotionLooks(arriving: [:], leaving: [:]))
      #expect(abs((motion.redrawProgress(at: 0.175) ?? 0) - 0.5) < 0.0001)
      return
    }

    #expect(motion.looks(at: 0.1).changing.count == count)
    #expect(motion.looks(at: 0.1).rings.count == count)
    let found = try motion.looks(at: 0.125).arriving[Sample.identifier("new")]
    let look = try #require(found)
    #expect(abs(look.opacity - 0.68464) < 0.0001)
  }

  @Test
  func `one identifier drawn as a box before and a note after is not altered`() throws {
    let before = try Sample.diagram()
    let after = try Sample.diagram(removing: ["lone"]).applying([
      .addNote(Sample.note("lone", pinnedTo: nil, at: Point(x: 300, y: 200))),
    ])

    let looks = Sample.motion(from: before, to: after).looks(at: 0.25)

    #expect(looks.changing.isEmpty)
    #expect(looks.rings.isEmpty)
    #expect(try looks.leaving[Sample.identifier("lone")] != nil)
    #expect(try looks.arriving[Sample.identifier("lone")] != nil)
  }
}

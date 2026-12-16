import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// What counts as altered is decided from what the two scenes draw: an item both draw as the
/// same kind of item but differently, whether or not its own diagram entry changed, as a group's
/// frame and an arrow's route change with their neighbours. Selection and where a new label would
/// go are not drawn, so they alter nothing; an item that arrives arrives, and is not altered too.
struct CanvasMotionAlteredTests {
  private static func identifier(_ name: String) throws -> ItemIdentifier {
    try ItemIdentifier(validating: name)
  }

  /// No difference between the diagrams: what is altered is read from the scenes alone.
  private static let unchanged = DiagramDifference(
    from: Diagram(title: "", direction: .down),
    to: Diagram(title: "", direction: .down),
  )

  private static func arrow(
    _ points: [Point],
    label: Rect? = Rect(x: 40, y: 40, width: 30, height: 16),
    text: String = "calls",
  ) throws -> SceneConnector {
    try SceneSample.connector(
      "c",
      points: points,
      line: SceneSample.line(width: 2),
      label: label.map { frame in
        SceneLabel(
          frame: frame,
          cornerRadius: 4,
          texts: [SceneText(
            text: text,
            role: .connectorLabel,
            frame: frame,
            isCentered: true,
            isStruckThrough: false,
          )],
        )
      },
    )
  }

  /// A group `g` round box `m`, box `x`, the arrow `c` and a note `n`.
  private static func scene(
    group: Rect = Rect(x: 0, y: 0, width: 200, height: 120),
    arrow: SceneConnector? = nil,
    note: Rect = Rect(x: 300, y: 300, width: 60, height: 40),
    selecting: Bool = false,
  ) throws -> DiagramScene {
    var frame = try SceneSample.shape("g", form: .frame, frame: group)
    frame.isSelected = selecting
    let member = try SceneSample.shape("m", frame: Rect(x: 20, y: 20, width: 80, height: 40))
    let other = try SceneSample.shape("x", frame: Rect(x: 300, y: 20, width: 80, height: 40))
    let connector = try arrow ?? Self.arrow([Point(x: 100, y: 40), Point(x: 300, y: 40)])
    return try SceneSample.scene(
      [frame, member, other],
      connectors: [connector],
      notes: [SceneSample.note(frame: note)],
    )
  }

  /// Scenes after, each against the plain scene before, with the items they alter.
  struct Case: Sendable, CustomTestStringConvertible {
    let name: String
    let after: @Sendable () throws -> DiagramScene
    let altered: Set<String>

    var testDescription: String {
      name
    }
  }

  static let cases = [
    Case(
      name: "the same",
      after: {
        try scene()
      },
      altered: [],
    ),
    Case(
      name: "only a group's frame",
      after: {
        try scene(group: Rect(x: 0, y: 0, width: 260, height: 120))
      },
      altered: ["g"],
    ),
    Case(
      name: "only an arrow's route, as many points",
      after: {
        try scene(arrow: arrow([Point(x: 100, y: 50), Point(x: 300, y: 50)]))
      },
      altered: ["c"],
    ),
    Case(
      name: "only an arrow's route, more points",
      after: {
        try scene(arrow: arrow([
          Point(x: 100, y: 40),
          Point(x: 200, y: 40),
          Point(x: 200, y: 60),
          Point(x: 300, y: 60),
        ]))
      },
      altered: ["c"],
    ),
    Case(
      name: "only a label's place",
      after: {
        try scene(arrow: arrow(
          [Point(x: 100, y: 40), Point(x: 300, y: 40)],
          label: Rect(x: 60, y: 40, width: 30, height: 16),
        ))
      },
      altered: ["c"],
    ),
    Case(
      name: "only a label's text",
      after: {
        try scene(arrow: arrow([Point(x: 100, y: 40), Point(x: 300, y: 40)], text: "rings"))
      },
      altered: ["c"],
    ),
    Case(
      name: "only a note's card",
      after: {
        try scene(note: Rect(x: 300, y: 300, width: 80, height: 40))
      },
      altered: ["n"],
    ),
    Case(
      name: "only the selection",
      after: {
        try scene(selecting: true)
      },
      altered: [],
    ),
    Case(
      name: "only where a new label would go",
      after: {
        var moved = try arrow([Point(x: 100, y: 40), Point(x: 300, y: 40)])
        moved.labelPoint = Point(x: 9, y: 9)
        return try scene(arrow: moved)
      },
      altered: [],
    ),
    Case(
      name: "a group, an arrow and a note at once",
      after: {
        try scene(
          group: Rect(x: 0, y: 0, width: 260, height: 120),
          arrow: arrow([Point(x: 100, y: 50), Point(x: 300, y: 50)]),
          note: Rect(x: 300, y: 310, width: 60, height: 40),
        )
      },
      altered: ["g", "c", "n"],
    ),
  ]

  @Test(arguments: cases)
  func `an item both scenes draw differently is altered, and only such an item`(
    item: Case,
  ) throws {
    let motion = try CanvasMotion(
      from: Self.scene(),
      to: item.after(),
      difference: Self.unchanged,
      arriving: [],
    )

    let looks = motion.looks(at: 0.125)

    #expect(Set(looks.changing.keys.map(\.rawValue)) == item.altered)
    #expect(looks.rings.isEmpty)
    #expect(abs(motion.duration - (item.altered.isEmpty ? 0 : 0.25)) < 0.000001)
  }

  /// The plain scene with a card `f` too.
  private static func sceneWithCard() throws -> DiagramScene {
    var scene = try Self.scene()
    scene.figures = try [SceneFigure(
      id: Self.identifier("f"),
      frame: Rect(x: 400, y: 300, width: 100, height: 60),
      pictureFrame: Rect(x: 410, y: 310, width: 80, height: 40),
      title: nil,
    )]
    return scene
  }

  /// Marks on one item of the scene with a card that are not drawn, by what they mark.
  static let unseen: [(String, @Sendable (inout DiagramScene) -> Void)] = [
    ("an arrow selected", { scene in
      scene.connectors[0].isSelected = true
    }),
    ("a note selected", { scene in
      scene.notes[0].isSelected = true
    }),
    ("a card selected", { scene in
      scene.figures[0].isSelected = true
    }),
    ("a box no longer resizable", { scene in
      scene.shapes[1].isResizable = false
    }),
  ]

  @Test(arguments: unseen, [false, true])
  func `a mark that is not drawn, put on or taken off between the scenes, alters nothing`(
    mark: (String, @Sendable (inout DiagramScene) -> Void),
    isMarkedAfter: Bool,
  ) throws {
    let plain = try Self.sceneWithCard()
    var marked = plain
    mark.1(&marked)
    try #require(marked != plain, "\(mark.0)")

    let motion = CanvasMotion(
      from: isMarkedAfter ? plain : marked,
      to: isMarkedAfter ? marked : plain,
      difference: Self.unchanged,
      arriving: [],
    )

    #expect(motion.looks(at: 0.125).changing.isEmpty, "\(mark.0)")
    #expect(motion.duration == 0, "\(mark.0)")
  }

  @Test
  func `an altered arrow that arrives arrives, and is not altered too`() throws {
    let after = try Self.scene(arrow: Self.arrow([Point(x: 100, y: 50), Point(x: 300, y: 50)]))

    let motion = try CanvasMotion(
      from: Self.scene(),
      to: after,
      difference: Self.unchanged,
      arriving: [Self.identifier("c")],
    )

    #expect(motion.looks(at: 0.1).changing.isEmpty)
    #expect(try motion.looks(at: 0.1).arriving[Self.identifier("c")] != nil)
    // It draws itself over 0.3 s, then its label fades in over 0.15 s.
    #expect(abs(motion.duration - 0.45) < 0.000001)
  }

  @Test(arguments: [-1, 0, 0.0625, 0.125, 0.25, 3])
  func `an altered item is drawn as before until its beat and as after from its end`(
    seconds: Double,
  ) throws {
    let motion = try CanvasMotion(
      from: Self.scene(),
      to: Self.scene(group: Rect(x: 0, y: 0, width: 260, height: 120)),
      difference: Self.unchanged,
      arriving: [],
    )

    let changed = try #require(motion.looks(at: seconds).changing[Self.identifier("g")])

    let expected = TimingCurve.easeInEaseOut.value(at: min(max(seconds, 0), 0.25) / 0.25)
    #expect(abs(changed - expected) < 0.000001)
  }
}

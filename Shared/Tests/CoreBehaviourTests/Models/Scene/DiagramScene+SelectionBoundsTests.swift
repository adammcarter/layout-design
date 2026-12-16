import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// The bounds of what is selected, which Zoom to Selection shows: the frames of the selected
/// shapes, the cards of the selected notes, and the route and label of the selected arrows.
struct DiagramSceneSelectionBoundsTests {
  /// A box, a second box, a note and an arrow whose label stands above its route, laid out
  /// from plain values.
  private static func scene() throws -> DiagramScene {
    try Sample.plainScene(
      [
        Sample.plainShape("a", frame: Rect(x: 0, y: 0, width: 100, height: 40)),
        Sample.plainShape("b", frame: Rect(x: 300, y: 200, width: 120, height: 60)),
      ],
      connectors: [
        Sample.plainConnector(
          "a--b",
          points: [Point(x: 100, y: 20), Point(x: 200, y: 20), Point(x: 200, y: 230)],
          label: Rect(x: 170, y: -30, width: 60, height: 20),
        ),
      ],
      notes: [Sample.plainNote("n", frame: Rect(x: -200, y: 400, width: 80, height: 60))],
    )
  }

  /// What is selected and the bounds it gives.
  struct Case: CustomTestStringConvertible {
    let name: String
    let selection: [String]
    let expected: Rect?

    var testDescription: String {
      name
    }
  }

  static let cases = [
    Case(name: "nothing selected", selection: [], expected: nil),
    Case(name: "one box", selection: ["a"], expected: Rect(x: 0, y: 0, width: 100, height: 40)),
    Case(
      name: "two boxes",
      selection: ["a", "b"],
      expected: Rect(x: 0, y: 0, width: 420, height: 260),
    ),
    Case(
      name: "a note",
      selection: ["n"],
      expected: Rect(x: -200, y: 400, width: 80, height: 60),
    ),
    Case(
      name: "an arrow: its route and its label",
      selection: ["a--b"],
      expected: Rect(x: 100, y: -30, width: 130, height: 260),
    ),
    Case(
      name: "a box, a note and an arrow",
      selection: ["a", "n", "a--b"],
      expected: Rect(x: -200, y: -30, width: 430, height: 490),
    ),
    Case(name: "an identifier the scene has nothing for", selection: ["gone"], expected: nil),
  ]

  @Test(arguments: cases)
  func `the selection's bounds hold everything selected and nothing else`(
    selectionCase: Case,
  ) throws {
    let scene = try Self.scene().selecting(Sample.identifiers(selectionCase.selection))

    #expect(scene.selectionBounds == selectionCase.expected)
  }

  @Test
  func `a scene that was never marked has no selection bounds`() throws {
    #expect(try Self.scene().selectionBounds == nil)
  }

  @Test
  func `an arrow with no label is bounded by its route alone`() throws {
    let scene = try Sample.plainScene(
      [],
      connectors: [
        Sample.plainConnector("line", points: [Point(x: 10, y: 50), Point(x: 90, y: 20)]),
      ],
    ).selecting(Sample.identifiers(["line"]))

    #expect(scene.selectionBounds == Rect(x: 10, y: 20, width: 80, height: 30))
  }

  @Test
  func `a group gives its frame, which holds what it holds`() throws {
    let scene = try Sample.scene(
      [
        Sample.shape("group", form: .frame),
        Sample.shape("a", at: Point(x: 100, y: 100), container: "group"),
        Sample.shape("b", at: Point(x: 260, y: 180), container: "group"),
      ],
      connectors: [],
    )
    let frames = Sample.frames(in: scene)
    let group = try #require(frames["group"])
    let first = try #require(frames["a"])
    let second = try #require(frames["b"])
    try #require(group != first.union(second))

    let bounds = try scene.selecting(Sample.identifiers(["group"])).selectionBounds

    #expect(bounds == group)
  }
}

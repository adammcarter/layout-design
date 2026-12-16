import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// A batch of edits from outside a window, made so that nothing moves by itself.
struct DiagramApplyingFromOutsideTests {
  /// Every shape's frame and every note's card in the scene, by id.
  private static func places(in scene: DiagramScene) -> [String: Rect] {
    let shapes = scene.shapes.map { shape in
      (shape.id.rawValue, shape.frame)
    }
    let notes = scene.notes.map { note in
      (note.id.rawValue, note.frame)
    }
    return Dictionary(uniqueKeysWithValues: shapes + notes)
  }

  /// The named items' places in the scene.
  private static func places(
    of names: [String],
    in scene: DiagramScene,
  ) -> [String: Rect] {
    places(in: scene).filter { entry in
      names.contains(entry.key)
    }
  }

  /// The saved place of the named shape or note.
  private static func position(
    of name: String,
    in diagram: Diagram,
  ) -> DiagramPosition? {
    let shape = diagram.shapes.first { $0.id.rawValue == name }
    let note = diagram.notes.first { $0.id.rawValue == name }
    return shape?.position ?? note?.position
  }

  /// The shapes and notes the scene draws, by id, except a frame that wraps what it holds.
  private static func placeable(in diagram: Diagram) -> [String] {
    let holders = Set(diagram.shapes.compactMap(\.container))
    let shapes = diagram.shapes.filter { shape in
      !(shape.form == .frame && shape.size == nil && holders.contains(shape.id))
    }
    return shapes.map(\.id.rawValue) + diagram.notes.map(\.id.rawValue)
  }

  private static let existing = ["a", "b", "c", "d", "e", "sized", "note-1", "note-2", "note-3"]

  @Test
  func `a small add into a diagram nobody has dragged moves nothing already there`() throws {
    let diagram = try DragSample.arranged()
    let before = DragSample.scene(of: diagram)

    let result = try diagram.applyingFromOutside(
      [
        .addShape(Sample.shape("f")),
        .addConnector(Sample.connector("f--a", from: "f", to: "a")),
      ],
      measurer: FixedWidthMeasurer(),
    )

    let after = DragSample.scene(of: result)
    #expect(Self.places(of: Self.existing, in: after) == Self.places(of: Self.existing, in: before))
  }

  @Test
  func `an added box is saved where the result draws it, not placed by a person`() throws {
    let diagram = try DragSample.arranged()

    let result = try diagram.applyingFromOutside(
      [.addShape(Sample.shape("f"))],
      measurer: FixedWidthMeasurer(),
    )

    let drawn = try #require(Self.places(in: DragSample.scene(of: result))["f"])
    #expect(
      Self.position(of: "f", in: result) == DiagramPosition(
        point: drawn.origin,
        isPlacedByPerson: false,
      ),
    )
  }

  @Test
  func `an added box keeps its landed place when a further edit is applied`() throws {
    let diagram = try DragSample.arranged()
    let first = try diagram.applyingFromOutside(
      [.addShape(Sample.shape("f"))],
      measurer: FixedWidthMeasurer(),
    )
    let landed = Self.places(of: ["f"], in: DragSample.scene(of: first))

    let second = try first.applyingFromOutside(
      [
        .addShape(Sample.shape("g", title: Sample.text(count: 40))),
        .addConnector(Sample.connector("g--f", from: "g", to: "f")),
      ],
      measurer: FixedWidthMeasurer(),
    )

    #expect(Self.places(of: ["f"], in: DragSample.scene(of: second)) == landed)
  }

  @Test
  func `removing a box that had no place is not refused and moves nothing else`() throws {
    let diagram = try DragSample.arranged()
    let before = DragSample.scene(of: diagram)

    let result = try diagram.applyingFromOutside(
      [.remove(Sample.identifier("c"))],
      measurer: FixedWidthMeasurer(),
    )

    #expect(!result.shapes.contains { $0.id.rawValue == "c" })
    let kept = ["a", "b", "d", "e", "sized", "note-1", "note-3"]
    #expect(
      Self.places(of: kept, in: DragSample.scene(of: result)) == Self.places(of: kept, in: before),
    )
  }

  @Test
  func `a whole-shape change of a box with no place keeps it where it was drawn`() throws {
    let diagram = try DragSample.arranged()
    let drawn = try #require(Self.places(in: DragSample.scene(of: diagram))["e"])
    var changed = try #require(diagram.shapes.first { $0.id.rawValue == "e" })
    changed.title = Sample.text(count: 25)

    let result = try diagram.applyingFromOutside(
      [.changeShape(changed)],
      measurer: FixedWidthMeasurer(),
    )

    #expect(
      Self.position(of: "e", in: result) == DiagramPosition(
        point: drawn.origin,
        isPlacedByPerson: false,
      ),
    )
  }

  @Test
  func `saved places are left alone and nothing is marked placed by a person`() throws {
    var laidOut = try Sample.shape("laid")
    laidOut.position = DiagramPosition(point: Point(x: 500, y: 500), isPlacedByPerson: false)
    let dragged = try Sample.shape("dragged", at: Point(x: 700, y: 0))
    let diagram = try Diagram(
      title: "Placed",
      direction: .down,
      shapes: [laidOut, dragged, Sample.shape("free")],
      connectors: [Sample.connector("laid--free", from: "laid", to: "free")],
      notes: [],
    )

    let result = try diagram.applyingFromOutside(
      [
        .addShape(Sample.shape("new")),
        .addConnector(Sample.connector("new--laid", from: "new", to: "laid")),
      ],
      measurer: FixedWidthMeasurer(),
    )

    #expect(Self.position(of: "laid", in: result) == laidOut.position)
    #expect(Self.position(of: "dragged", in: result) == dragged.position)
    let byPerson = result.shapes.filter { $0.position?.isPlacedByPerson == true }.map(\.id.rawValue)
    #expect(byPerson == ["dragged"])
  }

  @Test
  func `a first draft into an empty diagram is arranged and every place is saved`() throws {
    let draft = try DragSample.arranged()
    let edits = draft.shapes.map(DiagramEdit.addShape)
      + draft.connectors.map(DiagramEdit.addConnector)
      + draft.notes.map(DiagramEdit.addNote)
    let empty = Diagram(title: "Arranged", direction: .down)

    let result = try empty.applyingFromOutside(edits, measurer: FixedWidthMeasurer())

    let scene = DragSample.scene(of: result)
    #expect(Self.places(in: scene) == Self.places(in: DragSample.scene(of: draft)))
    for name in Self.placeable(in: result) {
      let drawn = try #require(Self.places(in: scene)[name])
      #expect(
        Self.position(of: name, in: result) == DiagramPosition(
          point: drawn.origin,
          isPlacedByPerson: false,
        ),
        "\(name)",
      )
    }
    #expect(Self.position(of: "outer", in: result) == nil)
    #expect(Self.position(of: "inner", in: result) == nil)
  }

  @Test
  func `after a first draft a second small edit moves nothing`() throws {
    let draft = try DragSample.arranged()
    let edits = draft.shapes.map(DiagramEdit.addShape)
      + draft.connectors.map(DiagramEdit.addConnector)
      + draft.notes.map(DiagramEdit.addNote)
    let first = try Diagram(title: "Arranged", direction: .down)
      .applyingFromOutside(edits, measurer: FixedWidthMeasurer())
    let before = DragSample.scene(of: first)

    let second = try first.applyingFromOutside(
      [
        .addShape(Sample.shape("f")),
        .addConnector(Sample.connector("c--f", from: "c", to: "f")),
      ],
      measurer: FixedWidthMeasurer(),
    )

    let after = DragSample.scene(of: second)
    #expect(Self.places(of: Self.existing, in: after) == Self.places(of: Self.existing, in: before))
  }

  @Test
  func `a refused batch throws the rule it breaks`() throws {
    let diagram = try DragSample.arranged()

    #expect(throws: try DiagramError.itemNotFound(Sample.identifier("missing"))) {
      try diagram.applyingFromOutside(
        [
          .addShape(Sample.shape("f")),
          .remove(Sample.identifier("missing")),
        ],
        measurer: FixedWidthMeasurer(),
      )
    }
  }
}

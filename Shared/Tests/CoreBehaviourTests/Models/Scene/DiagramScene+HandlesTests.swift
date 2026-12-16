import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

struct DiagramSceneHandlesTests {
  /// The nested diagram with a note on `w`.
  private static func nestedWithNote() throws -> Diagram {
    try DragSample.nested().applying([
      .addNote(Sample.note("note-1", pinnedTo: "w")),
      .addShape(Sample.shape("label", form: .textOnly, at: Point(x: 300, y: 500))),
    ])
  }

  @Test(arguments: [ShapeForm.rectangle, .ellipse, .diamond])
  func `one selected box shows eight handles at its frame's corners and side middles`(
    form: ShapeForm,
  ) throws {
    let frame = ResizeSample.frame
    let scene = try Sample.scene([
      Sample.shape("a", form: form, at: frame.origin, size: frame.size),
      Sample.box("b", x: 500),
    ])

    let selected = try scene.selecting([Sample.identifier("a")])

    let expected = HandleEdge.allCases.map { edge in
      SceneHandle(edge: edge, point: ResizeSample.point(of: edge, on: frame))
    }
    #expect(selected.handles.count == 8)
    #expect(Set(selected.handles) == Set(expected))
    #expect(selected.bounds == scene.bounds)
  }

  @Test(arguments: [[], ["x", "w"], ["note-1"], ["x--w"], ["inner"], ["outer"], ["label"]])
  func `nothing, two items, a note, an arrow, a wrapping frame or a text shape shows no handles`(
    names: [String],
  ) throws {
    let scene = try DragSample.scene(of: Self.nestedWithNote())

    let selected = try scene.selecting(Sample.identifiers(names))

    #expect(selected.handles.isEmpty)
  }

  @Test
  func `a frame with its own size shows handles round its own frame`() throws {
    let scene = try DragSample.scene(of: Self.nestedWithNote())
    let frame = try DragSample.frame(of: "holder", in: scene)

    let selected = try scene.selecting([Sample.identifier("holder")])

    #expect(Set(selected.handles.map(\.point)) == Set(HandleEdge.allCases.map { edge in
      ResizeSample.point(of: edge, on: frame)
    }))
  }

  @Test
  func `selecting something else takes the handles away`() throws {
    let scene = try DragSample.scene(of: Self.nestedWithNote())

    let moved = try scene.selecting([Sample.identifier("w")])
      .selecting(Sample.identifiers(["w", "x"]))

    #expect(moved.handles.isEmpty)
    #expect(try moved == scene.selecting(Sample.identifiers(["w", "x"])))
  }
}

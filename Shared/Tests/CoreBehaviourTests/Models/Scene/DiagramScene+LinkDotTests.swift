import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

struct DiagramSceneLinkDotTests {
  /// The nested diagram with a note on `w` and a text shape `label`.
  private static func nestedWithNote() throws -> Diagram {
    try DragSample.nested().applying([
      .addNote(Sample.note("note-1", pinnedTo: "w")),
      .addShape(Sample.shape("label", form: .textOnly, at: Point(x: 300, y: 500))),
    ])
  }

  /// Where the dot of a shape over the frame sits in a diagram flowing down.
  private static func bottomDot(
    of name: String,
    on frame: Rect,
  ) throws -> SceneLinkDot {
    try SceneLinkDot(
      shape: Sample.identifier(name),
      anchor: Point(x: frame.center.x, y: frame.maxY),
      side: .bottom,
    )
  }

  @Test(arguments: [
    (FlowDirection.right, HandleEdge.right, Point(x: 300, y: 150)),
    (.down, .bottom, Point(x: 200, y: 200)),
  ])
  func `one selected box shows the dot on the middle of the side the diagram flows towards`(
    direction: FlowDirection,
    side: HandleEdge,
    anchor: Point,
  ) throws {
    let scene = try DragSample.scene(of: LinkSample.boxes(direction))

    let selected = try scene.selecting([Sample.identifier("a")])

    #expect(try selected.linkDot == SceneLinkDot(
      shape: Sample.identifier("a"),
      anchor: anchor,
      side: side,
    ))
    #expect(selected.bounds == scene.bounds)
  }

  @Test(arguments: [ShapeForm.ellipse, .diamond])
  func `an ellipse and a diamond show the dot on their frame's side too`(form: ShapeForm) throws {
    let frame = ResizeSample.frame
    let scene = try Sample.scene([
      Sample.shape("a", form: form, at: frame.origin, size: frame.size),
      Sample.box("b", x: 500),
    ])

    let selected = try scene.selecting([Sample.identifier("a")])

    #expect(try selected.linkDot == Self.bottomDot(of: "a", on: frame))
  }

  @Test(arguments: [[], ["x", "w"], ["note-1"], ["x--w"], ["w", "note-1"]])
  func `nothing, two items, a note or an arrow selected shows no dot`(names: [String]) throws {
    let scene = try DragSample.scene(of: Self.nestedWithNote())

    let selected = try scene.selecting(Sample.identifiers(names))

    #expect(selected.linkDot == nil)
  }

  @Test(arguments: ["inner", "outer", "holder", "label"])
  func `a group, sized or wrapping, and a text shape show the dot too`(name: String) throws {
    let scene = try DragSample.scene(of: Self.nestedWithNote())
    let frame = try DragSample.frame(of: name, in: scene)

    let selected = try scene.selecting([Sample.identifier(name)])

    #expect(try selected.linkDot == Self.bottomDot(of: name, on: frame))
    #expect(selected.bounds == scene.bounds)
  }

  @Test
  func `selecting something else moves the dot, and selecting two takes it away`() throws {
    let scene = try DragSample.scene(of: Self.nestedWithNote())
    let frame = try DragSample.frame(of: "x", in: scene)

    let moved = try scene.selecting([Sample.identifier("w")]).selecting([Sample.identifier("x")])
    let gone = try moved.selecting(Sample.identifiers(["w", "x"]))

    #expect(try moved.linkDot == Self.bottomDot(of: "x", on: frame))
    #expect(gone.linkDot == nil)
  }
}

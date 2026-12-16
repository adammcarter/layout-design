import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

struct DiagramSceneSelectionTests {
  /// A point and the shape expected under it, if any.
  struct Probe: CustomTestStringConvertible {
    let point: Point
    let expected: String?

    var testDescription: String {
      "(\(point.x), \(point.y)) is \(expected ?? "empty canvas")"
    }
  }

  /// One shape of the form over a 100 by 40 frame at the origin.
  private static func lone(_ form: ShapeForm) throws -> DiagramScene {
    try Sample.plainScene([
      Sample.plainShape("a", form: form, frame: Rect(x: 0, y: 0, width: 100, height: 40)),
    ])
  }

  /// An outer frame, an inner frame inside it and a box inside that, in drawing order.
  private static func nested() throws -> DiagramScene {
    try Sample.plainScene([
      Sample.plainShape("outer", form: .frame, frame: Rect(x: 0, y: 0, width: 400, height: 300)),
      Sample.plainShape("inner", form: .frame, frame: Rect(x: 20, y: 20, width: 200, height: 150)),
      Sample.plainShape("box", frame: Rect(x: 40, y: 40, width: 100, height: 40)),
    ])
  }

  @Test(
    arguments: [
      Probe(point: Point(x: 50, y: 20), expected: "a"),
      Probe(point: Point(x: 0, y: 0), expected: "a"),
      Probe(point: Point(x: 100, y: 40), expected: "a"),
      Probe(point: Point(x: 100.5, y: 20), expected: nil),
      Probe(point: Point(x: 50, y: -0.5), expected: nil),
    ],
  )
  func `a rectangle is hit anywhere in its frame and nowhere outside it`(probe: Probe) throws {
    let scene = try Self.lone(.rectangle)

    #expect(scene.item(at: probe.point)?.rawValue == probe.expected)
  }

  @Test(
    arguments: [ShapeForm.ellipse, .diamond],
    [
      Probe(point: Point(x: 50, y: 20), expected: "a"),
      Probe(point: Point(x: 50, y: 0), expected: "a"),
      Probe(point: Point(x: 0, y: 20), expected: "a"),
      Probe(point: Point(x: 50, y: 1), expected: "a"),
      Probe(point: Point(x: 4, y: 3), expected: nil),
      Probe(point: Point(x: 96, y: 37), expected: nil),
      Probe(point: Point(x: 50, y: -1), expected: nil),
    ],
  )
  func `an ellipse or a diamond is hit inside its outline, not in the corners of its frame`(
    form: ShapeForm,
    probe: Probe,
  ) throws {
    let scene = try Self.lone(form)

    #expect(scene.item(at: probe.point)?.rawValue == probe.expected)
  }

  @Test
  func `an ellipse is hit where a diamond is not`() throws {
    let point = Point(x: 15, y: 8)

    #expect(try Self.lone(.ellipse).item(at: point)?.rawValue == "a")
    #expect(try Self.lone(.diamond).item(at: point) == nil)
  }

  @Test(
    arguments: [
      Probe(point: Point(x: 90, y: 60), expected: "box"),
      Probe(point: Point(x: 180, y: 150), expected: "inner"),
      Probe(point: Point(x: 30, y: 30), expected: "inner"),
      Probe(point: Point(x: 350, y: 250), expected: "outer"),
      Probe(point: Point(x: 10, y: 290), expected: "outer"),
      Probe(point: Point(x: 450, y: 50), expected: nil),
    ],
  )
  func `a box beats its frames, an inner frame the outer, and a frame is hit where uncovered`(
    probe: Probe,
  ) throws {
    let scene = try Self.nested()

    #expect(scene.item(at: probe.point)?.rawValue == probe.expected)
  }

  @Test(
    arguments: [
      Probe(point: Point(x: 75, y: 20), expected: "n"),
      Probe(point: Point(x: 25, y: 20), expected: "a"),
      Probe(point: Point(x: 120, y: 40), expected: "m"),
      Probe(point: Point(x: 60, y: 45), expected: "n"),
      Probe(point: Point(x: 180, y: 70), expected: "m"),
      Probe(point: Point(x: 250, y: 20), expected: nil),
    ],
  )
  func `a note's card is hit over every shape, and a later card over an earlier one`(
    probe: Probe,
  ) throws {
    let scene = try Sample.plainScene(
      [Sample.plainShape("a", frame: Rect(x: 0, y: 0, width: 100, height: 40))],
      notes: [
        Sample.plainNote("n", frame: Rect(x: 50, y: -10, width: 80, height: 60)),
        Sample.plainNote("m", frame: Rect(x: 110, y: 30, width: 80, height: 60)),
      ],
    )

    #expect(scene.item(at: probe.point)?.rawValue == probe.expected)
  }

  @Test
  func `selecting marks the shapes named and keeps the bounds`() throws {
    let scene = try Self.nested()

    let selected = try scene.selecting(Sample.identifiers(["inner", "box"]))

    #expect(selected.shapes.map(\.isSelected) == [false, true, true])
    #expect(selected.bounds == scene.bounds)
    #expect(selected.shapes.map(\.frame) == scene.shapes.map(\.frame))
  }

  @Test
  func `a shape is not selected until the scene is marked`() throws {
    let scene = try Sample.scene([Sample.box("a", x: 0)])

    #expect(scene.shapes.map(\.isSelected) == [false])
  }

  @Test
  func `an identifier the scene has no shape for marks nothing`() throws {
    let scene = try Self.nested()

    let selected = try scene.selecting(Sample.identifiers(["gone"]))

    #expect(selected == scene)
  }

  @Test
  func `marking again unmarks the shapes no longer named`() throws {
    let scene = try Self.nested()

    let selected = try scene
      .selecting(Sample.identifiers(["outer", "box"]))
      .selecting(Sample.identifiers(["inner"]))

    #expect(selected.shapes.map(\.isSelected) == [false, true, false])
  }

  @Test
  func `selecting marks the notes named as it marks shapes, and keeps the bounds`() throws {
    let scene = try Sample.plainScene(
      [Sample.plainShape("a", frame: Rect(x: 0, y: 0, width: 100, height: 40))],
      notes: [
        Sample.plainNote("n", frame: Rect(x: 50, y: -10, width: 80, height: 60)),
        Sample.plainNote("m", frame: Rect(x: 300, y: 30, width: 80, height: 60)),
      ],
    )

    let selected = try scene.selecting(Sample.identifiers(["a", "m"]))
    let again = try selected.selecting(Sample.identifiers(["n"]))

    #expect(selected.shapes.map(\.isSelected) == [true])
    #expect(selected.notes.map(\.isSelected) == [false, true])
    #expect(again.shapes.map(\.isSelected) == [false])
    #expect(again.notes.map(\.isSelected) == [true, false])
    #expect(selected.bounds == scene.bounds)
    #expect(selected.notes.map(\.frame) == scene.notes.map(\.frame))
  }

  @Test
  func `a note is not selected until the scene is marked`() throws {
    let scene = try Sample.scene(
      [Sample.box("a", x: 0)],
      connectors: [],
      notes: [Sample.note("note-1", pinnedTo: "a")],
    )

    #expect(scene.notes.map(\.isSelected) == [false])
  }
}

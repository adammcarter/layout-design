import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// An unsized shape and the size its form must give it.
struct SizeCase: Sendable, CustomTestStringConvertible {
  let testDescription: String
  let form: ShapeForm
  let title: String
  let subtitle: String
  let icon: DiagramIcon?
  let expected: Size
}

struct DiagramSceneFramesTests {
  static let sizeCases: [SizeCase] = [
    SizeCase(
      testDescription: "a short rectangle grows to the minimum width",
      form: .rectangle,
      title: "abc",
      subtitle: "",
      icon: nil,
      expected: Size(width: 120, height: 44),
    ),
    SizeCase(
      testDescription: "a rectangle with a subtitle is taller",
      form: .rectangle,
      title: "abc",
      subtitle: "de",
      icon: nil,
      expected: Size(width: 120, height: 60),
    ),
    SizeCase(
      testDescription: "a rectangle fits a title no wider than the wrap width",
      form: .rectangle,
      title: Sample.text(count: 19),
      subtitle: "",
      icon: nil,
      expected: Size(width: 12 + 133 + 12, height: 44),
    ),
    SizeCase(
      testDescription: "a rectangle with an icon makes room for it beside a title that fits",
      form: .rectangle,
      title: Sample.text(count: 14),
      subtitle: "",
      icon: .cloud,
      expected: Size(width: 12 + 22 + 10 + 98 + 12, height: 44),
    ),
    SizeCase(
      testDescription: "a rectangle fits a subtitle wider than its title",
      form: .rectangle,
      title: "ab",
      subtitle: Sample.text(count: 30),
      icon: nil,
      expected: Size(width: 12 + 210 + 12, height: 60),
    ),
    SizeCase(
      testDescription: "a long subtitle still stops at the maximum width",
      form: .rectangle,
      title: "ab",
      subtitle: Sample.text(count: 60),
      icon: nil,
      expected: Size(width: 320, height: 60),
    ),
    SizeCase(
      testDescription: "an empty title keeps the minimum width",
      form: .rectangle,
      title: "",
      subtitle: "",
      icon: nil,
      expected: Size(width: 120, height: 44),
    ),
    SizeCase(
      testDescription: "a short ellipse grows to the minimum width",
      form: .ellipse,
      title: "a",
      subtitle: "",
      icon: nil,
      expected: Size(width: 120, height: 64),
    ),
    SizeCase(
      testDescription: "an ellipse fits its text with room for its curve",
      form: .ellipse,
      title: Sample.text(count: 10),
      subtitle: "",
      icon: nil,
      expected: Size(width: 70 * 1.42 + 24, height: 64),
    ),
    SizeCase(
      testDescription: "an ellipse fits a title no wider than the wrap width",
      form: .ellipse,
      title: Sample.text(count: 19),
      subtitle: "",
      icon: nil,
      expected: Size(width: 133 * 1.42 + 24, height: 64),
    ),
    SizeCase(
      testDescription: "a short diamond grows to the minimum width",
      form: .diamond,
      title: "a",
      subtitle: "",
      icon: nil,
      expected: Size(width: 140, height: 88),
    ),
    SizeCase(
      testDescription: "a diamond fits its text with room for its points",
      form: .diamond,
      title: Sample.text(count: 10),
      subtitle: "ab",
      icon: nil,
      expected: Size(width: 70 * 2 + 24, height: 88),
    ),
    SizeCase(
      testDescription: "a diamond fits a title no wider than the wrap width",
      form: .diamond,
      title: Sample.text(count: 19),
      subtitle: "",
      icon: nil,
      expected: Size(width: 133 * 2 + 24, height: 88),
    ),
    SizeCase(
      testDescription: "text only is exactly its title",
      form: .textOnly,
      title: "abc",
      subtitle: "",
      icon: nil,
      expected: Size(width: 21, height: 16),
    ),
    SizeCase(
      testDescription: "text only is exactly its title and subtitle",
      form: .textOnly,
      title: "abc",
      subtitle: "abcde",
      icon: nil,
      expected: Size(width: 35, height: 16 + 2 + 14),
    ),
    SizeCase(
      testDescription: "an empty frame has its own size",
      form: .frame,
      title: "Group",
      subtitle: "",
      icon: nil,
      expected: Size(width: 200, height: 114),
    ),
  ]

  @Test(arguments: sizeCases)
  func `an unsized shape takes the size its form gives it`(sizeCase: SizeCase) throws {
    let shape = try Sample.shape(
      "a",
      form: sizeCase.form,
      title: sizeCase.title,
      subtitle: sizeCase.subtitle,
      icon: sizeCase.icon,
      at: Point(x: 30, y: -20),
    )

    let frame = try Sample.sceneShape(shape).frame

    #expect(frame == Rect(origin: Point(x: 30, y: -20), size: sizeCase.expected))
  }

  @Test(arguments: [ShapeForm.rectangle, .ellipse, .diamond, .textOnly, .frame])
  func `a placed, sized shape keeps exactly its frame`(form: ShapeForm) throws {
    let shape = try Sample.shape(
      "a",
      form: form,
      title: Sample.text(count: 80),
      at: Point(x: 12.5, y: -7),
      size: Size(width: 77, height: 41),
    )

    #expect(try Sample.sceneShape(shape).frame == Rect(x: 12.5, y: -7, width: 77, height: 41))
  }

  @Test
  func `a frame wraps the shapes inside it and ignores its own position`() throws {
    let scene = try Sample.scene([
      Sample.shape("group", form: .frame, at: Point(x: 900, y: 900)),
      Sample.shape(
        "a",
        at: Point(x: 100, y: 100),
        size: Size(width: 50, height: 40),
        container: "group",
      ),
      Sample.shape(
        "b",
        at: Point(x: 200, y: 150),
        size: Size(width: 60, height: 40),
        container: "group",
      ),
    ])

    #expect(Sample.frames(in: scene)["group"] == Rect(x: 84, y: 60, width: 192, height: 146))
  }

  @Test
  func `nested frames are wrapped inner first`() throws {
    let scene = try Sample.scene([
      Sample.shape("outer", form: .frame),
      Sample.shape("inner", form: .frame, container: "outer"),
      Sample.shape(
        "a",
        at: Point(x: 100, y: 100),
        size: Size(width: 50, height: 40),
        container: "inner",
      ),
    ])
    let frames = Sample.frames(in: scene)

    #expect(frames["inner"] == Rect(x: 84, y: 60, width: 82, height: 96))
    #expect(frames["outer"] == Rect(x: 68, y: 20, width: 114, height: 152))
  }

  @Test
  func `a sized frame keeps its size even with shapes inside`() throws {
    let scene = try Sample.scene([
      Sample.shape(
        "group",
        form: .frame,
        at: Point(x: 0, y: 0),
        size: Size(width: 500, height: 400),
      ),
      Sample.shape("a", at: Point(x: 100, y: 100), container: "group"),
    ])

    #expect(Sample.frames(in: scene)["group"] == Rect(x: 0, y: 0, width: 500, height: 400))
  }

  @Test
  func `unplaced shapes joined to nothing go in order right of the placed ones`() throws {
    let scene = try Sample.scene([
      Sample.shape("first-unplaced"),
      Sample.shape("placed", at: Point(x: 10, y: 20), size: Size(width: 100, height: 50)),
      Sample.shape("second-unplaced", size: Size(width: 80, height: 40)),
      Sample.shape("also-placed", at: Point(x: 300, y: 0), size: Size(width: 40, height: 40)),
    ])
    let frames = Sample.frames(in: scene)

    #expect(frames["first-unplaced"] == Rect(x: 380, y: 0, width: 120, height: 44))
    #expect(frames["second-unplaced"] == Rect(x: 540, y: 2, width: 80, height: 40))
  }

  @Test
  func `a frame wraps the new shapes inside it`() throws {
    let scene = try Sample.scene([
      Sample.shape("placed", at: Point(x: 0, y: 0), size: Size(width: 50, height: 50)),
      Sample.shape("group", form: .frame),
      Sample.shape("a", container: "group"),
      Sample.shape("b", size: Size(width: 80, height: 40), container: "group"),
    ])

    #expect(Sample.frames(in: scene)["group"] == Rect(x: 74, y: -40, width: 272, height: 100))
  }

  @Test
  func `an empty frame with no position lands like any shape`() throws {
    let scene = try Sample.scene([
      Sample.shape("placed", at: Point(x: 0, y: 0), size: Size(width: 50, height: 50)),
      Sample.shape("group", form: .frame),
    ])

    #expect(Sample.frames(in: scene)["group"] == Rect(x: 90, y: 0, width: 200, height: 114))
  }
}

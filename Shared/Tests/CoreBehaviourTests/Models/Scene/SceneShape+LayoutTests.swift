import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

struct SceneShapeLayoutTests {
  private static let box = Size(width: 200, height: 60)

  @Test
  func `with an icon, texts start after it and are left-aligned`() throws {
    let shape = try Sample.shape(
      "a",
      title: "abc",
      subtitle: "de",
      icon: .cloud,
      at: .zero,
      size: Self.box,
    )

    let scene = try Sample.sceneShape(shape)

    #expect(scene.icon?.frame == Rect(x: 12, y: 19, width: 22, height: 22))
    #expect(scene.texts.map(\.frame) == [
      Rect(x: 44, y: 14, width: 21, height: 16),
      Rect(x: 44, y: 32, width: 14, height: 14),
    ])
    #expect(scene.texts.map(\.role) == [.title, .subtitle])
    #expect(scene.texts.allSatisfy { !$0.isCentered })
  }

  @Test
  func `without an icon, texts are centred`() throws {
    let shape = try Sample.shape("a", title: "abc", subtitle: "de", at: .zero, size: Self.box)

    let scene = try Sample.sceneShape(shape)

    #expect(scene.icon == nil)
    #expect(scene.texts.map(\.frame) == [
      Rect(x: 89.5, y: 14, width: 21, height: 16),
      Rect(x: 93, y: 32, width: 14, height: 14),
    ])
    let areAllCentered = scene.texts.allSatisfy(\.isCentered)
    #expect(areAllCentered)
  }

  @Test(arguments: [true, false])
  func `a title alone is centred vertically`(hasIcon: Bool) throws {
    let shape = try Sample.shape(
      "a",
      title: "abc",
      icon: hasIcon ? .tray : nil,
      at: .zero,
      size: Self.box,
    )

    let texts = try Sample.sceneShape(shape).texts

    #expect(texts.map(\.frame) == [Rect(x: hasIcon ? 44 : 89.5, y: 22, width: 21, height: 16)])
  }

  @Test(arguments: [true, false])
  func `a long title is cut to the room inside the padding`(hasIcon: Bool) throws {
    let shape = try Sample.shape(
      "a",
      title: Sample.text(count: 40),
      icon: hasIcon ? .tray : nil,
      at: .zero,
      size: Self.box,
    )

    let title = try #require(Sample.sceneShape(shape).texts.first)

    #expect(title.frame == Rect(
      x: hasIcon ? 44 : 12,
      y: 22,
      width: hasIcon ? 144 : 176,
      height: 16,
    ))
  }

  @Test
  func `unsized text only fits its text exactly`() throws {
    let shape = try Sample.shape(
      "a",
      form: .textOnly,
      title: "abc",
      subtitle: "abcde",
      at: Point(x: 5, y: 5),
    )

    let scene = try Sample.sceneShape(shape)

    #expect(scene.texts.map(\.frame) == [
      Rect(x: 12, y: 5, width: 21, height: 16),
      Rect(x: 5, y: 23, width: 35, height: 14),
    ])
  }

  @Test
  func `a frame shows its title in a label above its corner, and nothing else`() throws {
    var shape = try Sample.shape(
      "group",
      form: .frame,
      title: "Group",
      subtitle: "Not drawn",
      icon: .cloud,
      at: Point(x: 100, y: 100),
      size: Size(width: 300, height: 200),
    )
    shape.badge = nil

    let scene = try Sample.sceneShape(shape)

    #expect(scene.icon == nil)
    #expect(scene.texts == [
      SceneText(
        text: "Group",
        role: .frameTitle,
        frame: Rect(x: 100 + 10 + 8, y: 100 - 10 + 3, width: 35, height: 14),
        isCentered: false,
        isStruckThrough: false,
      ),
    ])
  }

  @Test
  func `a frame with no title keeps a blank title a short word wide, so its label is drawn`(
  ) throws {
    let shape = try Sample.shape("group", form: .frame, title: "", at: .zero)

    #expect(try Sample.sceneShape(shape).texts == [
      SceneText(
        text: "",
        role: .frameTitle,
        frame: Rect(x: 10 + 8, y: -10 + 3, width: 40, height: 14),
        isCentered: false,
        isStruckThrough: false,
      ),
    ])
  }

  @Test
  func `a badge rises above the top edge near the right edge`() throws {
    var shape = try Sample.shape("a", at: .zero, size: Size(width: 100, height: 50))
    shape.badge = DiagramBadge(text: "NEW", color: Sample.fill)

    let badge = try #require(Sample.sceneShape(shape).badge)

    #expect(badge == SceneBadge(
      text: "NEW",
      color: Sample.fill,
      frame: Rect(x: 100 - 8 - 33, y: -13, width: 21 + 12, height: 11 + 4),
    ))
  }

  @Test(
    arguments: [
      (ShapeForm.rectangle, true),
      (.ellipse, true),
      (.diamond, true),
      (.frame, false),
      (.textOnly, false),
    ],
  )
  func `every form but frame and text only has a base`(
    form: ShapeForm,
    hasBase: Bool,
  ) throws {
    let shape = try Sample.shape("a", form: form, at: .zero)

    #expect(try Sample.sceneShape(shape).hasBase == hasBase)
  }

  @Test
  func `stored values pass through untouched`() throws {
    let shape = try Sample.shape("a", form: .diamond, at: .zero)

    let scene = try Sample.sceneShape(shape)

    #expect(scene.id == shape.id)
    #expect(scene.form == shape.form)
    #expect(scene.fill == shape.fill)
    #expect(scene.outline == shape.outline)
    #expect(scene.cornerRadius == shape.cornerRadius)
  }
}

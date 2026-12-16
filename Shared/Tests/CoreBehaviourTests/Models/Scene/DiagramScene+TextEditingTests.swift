import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

struct DiagramSceneTextEditingTests {
  /// The scene of the text sample with the named item's text being edited, from a
  /// double-click on the point, or on the item's middle, and typed over with the text, if
  /// any: the scene shows the diagram as the session shows it, as a window does.
  private static func editing(
    _ name: String,
    at point: Point? = nil,
    in diagram: Diagram? = nil,
    typing typed: String? = nil,
  ) throws -> (scene: DiagramScene, editor: SceneTextEditor) {
    let diagram = try diagram ?? TextSample.diagram()
    var session = CanvasSession()
    try session.doubleClick(
      at: point ?? TextSample.middle(of: name, in: TextSample.scene(of: diagram)),
      of: diagram,
    )
    if let typed {
      session.endTextEdit(.changed(text: typed), on: diagram)
    }
    let edit = try #require(session.textEdit)
    let scene = TextSample.scene(of: session.shown(diagram))
    let editor = try #require(scene.textEditor(for: edit, measurer: FixedWidthMeasurer()))
    return (scene.showing(textEditor: editor), editor)
  }

  private static func shape(
    _ name: String,
    in scene: DiagramScene,
  ) throws -> SceneShape {
    try #require(scene.shapes.first { $0.id.rawValue == name })
  }

  /// The line a one-line text takes as the painter draws it: as wide as the measured text,
  /// about the middle of a centred text's frame or from the left edge of a left-aligned one,
  /// one line high about its frame's middle.
  private static func line(
    of text: SceneText,
    width: Double,
  ) -> Rect {
    let height = FixedWidthMeasurer.height(of: text.role)
    return Rect(
      x: text.isCentered ? text.frame.center.x - width / 2 : text.frame.minX,
      y: text.frame.center.y - height / 2,
      width: width,
      height: height,
    )
  }

  @Test
  func `a box's editor is its title's line, as wide as the title, about its middle`() throws {
    let (scene, editor) = try Self.editing("a")
    let shape = try Self.shape("a", in: scene)
    let title = try #require(shape.texts.first { $0.role == .title })

    #expect(editor.item == shape.id)
    #expect(editor.text == "Orders")
    #expect(editor.role == .title)
    #expect(!editor.allowsLineBreaks)
    #expect(editor.lineGap == 0)
    #expect(editor.frame == Rect(
      x: title.frame.center.x - 21,
      y: title.frame.minY,
      width: 42,
      height: 16,
    ))
  }

  @Test
  func `a box with an icon has its editor beside the icon, where its title starts`() throws {
    let (scene, editor) = try Self.editing("i")
    let shape = try Self.shape("i", in: scene)
    let title = try #require(shape.texts.first { $0.role == .title })
    let icon = try #require(shape.icon)

    #expect(editor.text == "Payments")
    #expect(title.frame.minX == icon.frame.maxX + 10)
    #expect(editor.frame == Rect(x: title.frame.minX, y: title.frame.minY, width: 56, height: 16))
  }

  @Test
  func `a box with no title has an editor half a short word wide from its middle`() throws {
    let diagram = try Diagram(
      title: "Untitled",
      direction: .down,
      shapes: [
        Sample.shape(
          "a",
          title: "",
          at: Point(x: 100, y: 100),
          size: Size(width: 100, height: 40),
        ),
      ],
      connectors: [],
      notes: [],
    )
    let (scene, editor) = try Self.editing("a", in: diagram)
    let frame = try Self.shape("a", in: scene).frame

    #expect(editor.text.isEmpty)
    #expect(editor.frame == Rect(x: frame.center.x, y: frame.center.y - 8, width: 20, height: 16))
  }

  @Test
  func `a group's editor starts at its title, as wide as the title`() throws {
    let (scene, editor) = try Self.editing("g", at: Point(x: 800, y: 400))
    let shape = try Self.shape("g", in: scene)
    let title = try #require(shape.texts.first)

    #expect(editor.role == .frameTitle)
    #expect(editor.text == "Group")
    #expect(editor.frame == Rect(origin: title.frame.origin, size: Size(width: 35, height: 14)))
  }

  @Test
  func `a note's editor is its card inside the padding, holding the whole text, lines 2 apart`(
  ) throws {
    let (scene, editor) = try Self.editing("note-1")
    let note = try #require(scene.notes.first)
    let first = try #require(note.texts.first)
    let second = try #require(note.texts.last)

    #expect(editor.text == TextSample.noteText)
    #expect(editor.role == .note)
    #expect(editor.allowsLineBreaks)
    #expect(editor.lineGap == 2)
    #expect(editor.frame == note.frame.insetBy(horizontal: 11, vertical: 9))
    #expect(editor.frame.origin == first.frame.origin)
    #expect(editor.frame.size.width == first.frame.size.width)
    #expect(second.frame.minY - first.frame.maxY == editor.lineGap)
  }

  @Test
  func `a labelled arrow's editor is its label's line, as wide as the label, about its middle`(
  ) throws {
    let (scene, editor) = try Self.editing("a--b")
    let label = try #require(scene.connectors.first?.label)
    let text = try #require(label.texts.first)

    #expect(editor.text == "calls")
    #expect(editor.role == .connectorLabel)
    #expect(!editor.allowsLineBreaks)
    #expect(editor.frame == Rect(
      x: text.frame.center.x - 17.5,
      y: text.frame.minY,
      width: 35,
      height: 13,
    ))
  }

  @Test
  func `an arrow with no label has an editor half a short word wide from its label's middle`(
  ) throws {
    let diagram = try TextSample.diagram()
    let point = try TextSample.onLine(of: "b--i", in: TextSample.scene(of: diagram))
    let (_, editor) = try Self.editing("b--i", at: point, in: diagram)
    var labelled = try TextSample.connector("b--i", in: diagram)
    labelled.label = "x"
    let withLabel = try TextSample.scene(of: diagram.applying([.changeConnector(labelled)]))
    let pill = try #require(withLabel.connectors.first { $0.id.rawValue == "b--i" }?.label)

    #expect(editor.text.isEmpty)
    #expect(editor.frame == Rect(
      x: pill.frame.center.x,
      y: pill.frame.center.y - 6.5,
      width: 20,
      height: 13,
    ))
  }

  /// An item whose text is typed over, and the text it is given.
  struct Typing: CustomTestStringConvertible, Sendable {
    let name: String
    let item: String
    let typed: String

    var testDescription: String {
      name
    }
  }

  @Test(arguments: [
    Typing(name: "a box", item: "a", typed: "Invoices and refunds"),
    Typing(name: "a box with an icon", item: "i", typed: "Pay"),
    Typing(name: "a group", item: "g", typed: "Billing and more"),
    Typing(name: "a label", item: "a--b", typed: "sends every order"),
  ])
  func `the editor holds the text as typed, on the line the re-flowed scene draws it on`(
    typing: Typing,
  ) throws {
    let point: Point? = typing.item == "g" ? Point(x: 800, y: 400) : nil
    let (scene, editor) = try Self.editing(typing.item, at: point, typing: typing.typed)
    let drawn = try #require(
      scene.shapes.first { $0.id.rawValue == typing.item }?.texts.first
        ?? scene.connectors.first { $0.id.rawValue == typing.item }?.label?.texts.first,
    )

    #expect(editor.text == typing.typed)
    #expect(drawn.text == typing.typed)
    #expect(editor.frame == Self.line(of: drawn, width: Double(typing.typed.count) * 7))
  }

  @Test
  func `a note's editor holds the text as typed, over the re-flowed card`() throws {
    let typed = "one\ntwo\nthree\nfour"
    let (scene, editor) = try Self.editing("note-1", typing: typed)
    let note = try #require(scene.notes.first)

    #expect(editor.text == typed)
    #expect(note.texts.map(\.text) == ["one", "two", "three", "four"])
    #expect(editor.frame == note.frame.insetBy(horizontal: 11, vertical: 9))
  }

  @Test(arguments: ["a", "i", "note-1", "a--b"])
  func `every text is painted, the edited one included, and nothing else changes`(
    name: String,
  ) throws {
    let diagram = try TextSample.diagram()
    let plain = TextSample.scene(of: diagram)
    let (scene, _) = try Self.editing(name)

    #expect(scene.bounds == plain.bounds)
    #expect(scene.shapes == plain.shapes)
    #expect(scene.connectors == plain.connectors)
    #expect(scene.notes == plain.notes)
    #expect(scene.paintedTexts == plain.paintedTexts)
    #expect(plain.paintedTexts.count == plain.shapes.flatMap(\.texts).count
      + plain.connectors.compactMap(\.label).flatMap(\.texts).count
      + plain.notes.flatMap(\.texts).count)
  }

  @Test
  func `a wrapped title is edited on one line, whole, its second line hidden`() throws {
    let title = "Orders reconciliation and settlement svc"
    var shape = try TextSample.shape("a", in: TextSample.diagram())
    shape.title = title
    let diagram = try TextSample.diagram().applying([.changeShape(shape)])
    let saved = try Self.shape("a", in: TextSample.scene(of: diagram))
    try #require(saved.texts.filter { $0.role == .title }.count == 2)

    let (scene, editor) = try Self.editing("a", in: diagram)

    let titles = try Self.shape("a", in: scene).texts.filter { $0.role == .title }
    #expect(titles.map(\.text) == [title])
    #expect(titles.first?.frame == editor.frame)
    #expect(editor.text == title)
    #expect(!editor.allowsLineBreaks)
  }

  @Test
  func `a title edited is drawn whole where the saved one would be cut to its room`() throws {
    let diagram = try TextSample.diagram()
    let typed = "A title far too long for its box"
    let (scene, editor) = try Self.editing("b", in: diagram, typing: typed)
    var shape = try TextSample.shape("b", in: diagram)
    shape.title = typed
    let saved = try TextSample.scene(of: diagram.applying([.changeShape(shape)]))
    let cut = try #require(Self.shape("b", in: saved).texts.first)
    let whole = try #require(Self.shape("b", in: scene).texts.first)

    #expect(cut.frame.size.width < Double(typed.count) * 7)
    #expect(whole.frame.size.width == Double(typed.count) * 7)
    #expect(whole.frame.center == cut.frame.center)
    #expect(whole.frame == editor.frame)
    #expect(whole.text == typed)
  }

  @Test
  func `the bounds grow to hold a text drawn whole past them, and nothing else changes`() throws {
    let typed = Sample.text(count: 200)
    let (scene, editor) = try Self.editing("b", typing: typed)
    let plain = scene.showing(textEditor: nil)
    let diagram = try TextSample.diagram()
    var shape = try TextSample.shape("b", in: diagram)
    shape.title = typed
    let unwidened = try TextSample.scene(of: diagram.applying([.changeShape(shape)]))
    let bounds = try #require(unwidened.bounds)

    #expect(bounds.union(editor.frame) != bounds)
    #expect(scene.bounds == bounds.union(editor.frame))
    #expect(plain.connectors == unwidened.connectors)
    #expect(plain.notes == unwidened.notes)
  }

  @Test
  func `a label edited is drawn whole where the saved one would be cut to its widest`() throws {
    let typed = Sample.text(count: 50)
    let (scene, editor) = try Self.editing("a--b", typing: typed)
    let whole = try #require(scene.connectors.first?.label?.texts.first)

    #expect(Double(typed.count) * 7 > 240)
    #expect(whole.frame.size.width == Double(typed.count) * 7)
    #expect(whole.frame == editor.frame)
  }

  /// The text sample with a text shape `t` reading "Label" at (400, 300), sized to its words.
  private static func withTextShape() throws -> Diagram {
    try TextSample.diagram().applying([
      .addShape(Sample.shape("t", form: .textOnly, title: "Label", at: Point(x: 400, y: 300))),
    ])
  }

  @Test(arguments: ["", "   "])
  func `a text shape's title the rules refuse is drawn as typed, from where its first glyph was`(
    typed: String,
  ) throws {
    let diagram = try Self.withTextShape()
    let plain = TextSample.scene(of: diagram)
    let old = try #require(Self.shape("t", in: plain).texts.first { $0.role == .title })
    let (scene, editor) = try Self.editing("t", in: diagram, typing: typed)
    let shape = try Self.shape("t", in: scene)
    let drawn = try #require(shape.texts.first { $0.role == .title })
    let origin = Self.line(of: old, width: 35).origin

    #expect(editor.text == typed)
    #expect(editor.frame == Rect(
      origin: origin,
      size: Size(width: typed.isEmpty ? 40 : Double(typed.count) * 7, height: 16),
    ))
    #expect(drawn.text == typed)
    #expect(drawn.frame == editor.frame)
    #expect(try shape.frame == Self.shape("t", in: plain).frame.union(editor.frame))
    #expect(scene.bounds == plain.bounds)
    #expect(scene.shapes.filter { $0.id != shape.id } == plain.shapes.filter { $0.id != shape.id })
    #expect(scene.connectors == plain.connectors)
    #expect(scene.notes == plain.notes)
  }

  @Test
  func `a text shape typed again after emptying is drawn as the saved one would be`() throws {
    let diagram = try Self.withTextShape()
    let typed = "Labels and more"
    let (scene, editor) = try Self.editing("t", in: diagram, typing: typed)
    var shape = try TextSample.shape("t", in: diagram)
    shape.title = typed
    let saved = try TextSample.scene(of: diagram.applying([.changeShape(shape)]))
    let drawn = try #require(Self.shape("t", in: scene).texts.first)

    #expect(scene.shapes == saved.shapes)
    #expect(editor.frame == Self.line(of: drawn, width: Double(typed.count) * 7))
  }

  @Test
  func `no edit gives no editor`() throws {
    let scene = try TextSample.scene(of: TextSample.diagram())

    #expect(scene.textEditor(for: nil, measurer: FixedWidthMeasurer()) == nil)
    #expect(scene.textEditor == nil)
  }
}

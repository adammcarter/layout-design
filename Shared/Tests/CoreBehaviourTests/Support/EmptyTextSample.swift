import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// A diagram whose texts are emptied, the items in it by kind, and the scenes the window
/// draws while each is edited empty and once it is saved empty.
enum EmptyTextSample {
  /// The narrowest a kept blank line may be: a short word, four characters of the measurer.
  static let shortWord = 4 * FixedWidthMeasurer.characterWidth

  /// Boxes `icon` (an icon, a title), `icon2` (an icon, a title and a second line), `two` (a
  /// title and a second line), `plain`, the ellipse `ell` and the diamond `dia`, all sized
  /// to their text; the group `g`, 200 by 120; the text shape `t` reading "Hi"; `calls`
  /// labelled from `icon` to `plain` and `plain--ell` with no label; `note-1` of one line
  /// pinned to `plain` and `note-2` of three lines pinned to `two`. Everything is placed by a
  /// person.
  static func diagram() throws -> Diagram {
    try Diagram(
      title: "Empty",
      direction: .down,
      shapes: [
        Sample.shape("icon", title: "Payments", icon: .hexagon, at: Point(x: 100, y: 100)),
        Sample.shape(
          "icon2",
          title: "Payments",
          subtitle: "Card and bank",
          icon: .hexagon,
          at: Point(x: 100, y: 300),
        ),
        Sample.shape("two", title: "Orders", subtitle: "Second line", at: Point(x: 100, y: 500)),
        Sample.shape("plain", title: "Orders", at: Point(x: 400, y: 100)),
        Sample.shape("ell", form: .ellipse, title: "Start", at: Point(x: 400, y: 300)),
        Sample.shape("dia", form: .diamond, title: "Choose", at: Point(x: 400, y: 500)),
        Sample.shape(
          "g",
          form: .frame,
          title: "Group",
          at: Point(x: 700, y: 300),
          size: Size(width: 200, height: 120),
        ),
        Sample.shape("t", form: .textOnly, title: "Hi", at: Point(x: 700, y: 600)),
      ],
      connectors: [
        Sample.connector("calls", from: "icon", to: "plain", label: "calls"),
        Sample.connector("plain--ell", from: "plain", to: "ell"),
      ],
      notes: [
        Sample.note("note-1", text: "one", pinnedTo: "plain", at: Point(x: 1000, y: 100)),
        Sample.note(
          "note-2",
          text: "one\ntwo\nthree",
          pinnedTo: "two",
          at: Point(x: 1000, y: 300),
        ),
      ],
    )
  }

  /// Where the caret of an empty text stands against the first glyph typed into it.
  enum Alignment: Sendable {
    /// At the glyph's left edge.
    case left
    /// At the glyph's middle.
    case middle
  }

  /// An item whose text is emptied, where a double-click starts its edit, and how its text
  /// is aligned.
  struct Emptied: CustomTestStringConvertible, Equatable, Sendable {
    let name: String
    let item: String
    let alignment: Alignment
    var start = Start.middle

    var testDescription: String {
      name
    }
  }

  /// Where the double-click that starts the edit lands.
  enum Start: Sendable {
    /// The middle of the item: a shape's frame, a note's card or a connector's label.
    case middle
    /// Inside a group, below its top edge.
    case insideGroup
    /// Just inside a group's top-left corner.
    case groupCorner
    /// On the middle of a connector's line.
    case onLine
  }

  static let boxes = [
    Emptied(name: "a box with an icon", item: "icon", alignment: .left),
    Emptied(name: "a box with an icon and a second line", item: "icon2", alignment: .left),
    Emptied(name: "a box with a second line", item: "two", alignment: .middle),
    Emptied(name: "a box with no icon", item: "plain", alignment: .middle),
    Emptied(name: "an ellipse", item: "ell", alignment: .middle),
    Emptied(name: "a diamond", item: "dia", alignment: .middle),
  ]

  static let group = Emptied(name: "a group", item: "g", alignment: .left, start: .insideGroup)
  static let textShape = Emptied(name: "a text shape", item: "t", alignment: .left)
  static let notes = [
    Emptied(name: "a note of one line", item: "note-1", alignment: .left),
    Emptied(name: "a note of three lines", item: "note-2", alignment: .left),
  ]

  static let label = Emptied(name: "a label", item: "calls", alignment: .middle)
  static let newLabel = Emptied(
    name: "a new label",
    item: "plain--ell",
    alignment: .middle,
    start: .onLine,
  )

  static let everyKind = boxes + [group, textShape] + notes + [label, newLabel]

  /// The session with the item's edit started by a double-click, and typed over with the
  /// text, if any.
  static func session(
    _ emptied: Emptied,
    on diagram: Diagram,
    typing typed: String?,
  ) throws -> CanvasSession {
    let scene = TextSample.scene(of: diagram)
    let point = switch emptied.start {
    case .middle:
      try TextSample.middle(of: emptied.item, in: scene)
    case .insideGroup:
      try DragSample.middle(of: emptied.item, in: scene)
    case .groupCorner:
      try DragSample.point(DragSample.frame(of: emptied.item, in: scene).origin, movedBy: 4, 4)
    case .onLine:
      try TextSample.onLine(of: emptied.item, in: scene)
    }
    var session = CanvasSession()
    session.doubleClick(at: point, of: diagram)
    if let typed {
      session.endTextEdit(.changed(text: typed), on: diagram)
    }
    return session
  }

  /// The scene the window draws while the item's text is edited, typed over with the text,
  /// if any, and the editor over it.
  static func editing(
    _ emptied: Emptied,
    in diagram: Diagram? = nil,
    typing typed: String? = "",
  ) throws -> (scene: DiagramScene, editor: SceneTextEditor) {
    let diagram = try diagram ?? Self.diagram()
    let session = try session(emptied, on: diagram, typing: typed)
    let edit = try #require(session.textEdit)
    #expect(edit.item.rawValue == emptied.item)
    let scene = TextSample.scene(of: session.shown(diagram))
    let editor = try #require(scene.textEditor(for: edit, measurer: FixedWidthMeasurer()))
    return (scene.showing(textEditor: editor), editor)
  }

  /// The scene of the diagram with the item's text saved empty.
  static func saved(
    _ emptied: Emptied,
    in diagram: Diagram? = nil,
  ) throws -> DiagramScene {
    let diagram = try diagram ?? Self.diagram()
    var session = try session(emptied, on: diagram, typing: nil)
    session.endTextEdit(.ended(text: ""), on: diagram)
    return try TextSample.scene(of: diagram.applying(session.edits(on: diagram)))
  }

  static func shape(
    _ name: String,
    in scene: DiagramScene,
  ) throws -> SceneShape {
    try #require(scene.shapes.first { $0.id.rawValue == name })
  }

  static func note(
    _ name: String,
    in scene: DiagramScene,
  ) throws -> SceneNote {
    try #require(scene.notes.first { $0.id.rawValue == name })
  }

  static func connector(
    _ name: String,
    in scene: DiagramScene,
  ) throws -> SceneConnector {
    try #require(scene.connectors.first { $0.id.rawValue == name })
  }

  /// Whether the inner rectangle lies wholly inside the outer one.
  static func isInside(
    _ inner: Rect,
    _ outer: Rect,
  ) -> Bool {
    inner.minX >= outer.minX && inner.minY >= outer.minY
      && inner.maxX <= outer.maxX && inner.maxY <= outer.maxY
  }

  /// The space the item keeps for its text in the scene: a box's frame, a group's strip, a
  /// text shape's frame, a note's card, a label's pill.
  static func keptSpace(
    of emptied: Emptied,
    in scene: DiagramScene,
  ) throws -> Rect {
    if let shape = scene.shapes.first(where: { $0.id.rawValue == emptied.item }) {
      guard shape.form == .frame else {
        return shape.frame
      }

      return try #require(shape.texts.first { $0.role == .frameTitle }).frame
    }
    if let note = scene.notes.first(where: { $0.id.rawValue == emptied.item }) {
      return note.frame
    }
    return try #require(Self.connector(emptied.item, in: scene).label).frame
  }

  /// The one text the item draws in the edited role once one character is typed.
  static func typedGlyph(
    of emptied: Emptied,
    in scene: DiagramScene,
  ) throws -> SceneText {
    let texts = scene.shapes.first { $0.id.rawValue == emptied.item }?.texts
      ?? scene.notes.first { $0.id.rawValue == emptied.item }?.texts
      ?? scene.connectors.first { $0.id.rawValue == emptied.item }?.label?.texts
      ?? []
    return try #require(texts.first { text in
      text.text == "x" && text.role != .subtitle
    })
  }

  /// Every other shape's place and every other note's card, by name.
  static func others(
    of item: String,
    in scene: DiagramScene,
  ) -> [String: Rect] {
    var frames: [String: Rect] = [:]
    for shape in scene.shapes where shape.id.rawValue != item {
      frames[shape.id.rawValue] = Rect(origin: shape.frame.origin, size: .zero)
    }
    for note in scene.notes where note.id.rawValue != item {
      frames[note.id.rawValue] = note.frame
    }
    return frames
  }

  /// Items of the arranged sample, which nobody placed, whose texts are emptied.
  static let arrangedItems = [
    Emptied(name: "a box", item: "a", alignment: .middle),
    Emptied(name: "a box sized to a long title", item: "b", alignment: .middle),
    Emptied(name: "a pinned note", item: "note-1", alignment: .left),
    Emptied(name: "a label", item: "c--d", alignment: .middle),
    Emptied(name: "an ellipse", item: "c", alignment: .middle),
    Emptied(name: "a group", item: "outer", alignment: .left, start: .groupCorner),
  ]
}

import CoreDiagram
import CoreGeometry

public extension DiagramScene {
  /// The scene with the control of an edit in place over it, or with none when it is nil. The
  /// painter still draws every text; a one-line text being edited is drawn whole, as wide as
  /// the editor's line, where it would otherwise be cut to its room, so the control's caret
  /// always has a glyph to stand by, and the bounds grow to hold that line. A shape's title
  /// that is not the editor's text, as when the diagram's rules refuse the typed text and the
  /// scene shows the diagram without it, is drawn as the editor holds it, on the editor's line:
  /// nothing at all for an empty text, and an emptied text shape's frame holds the editor's
  /// line. An empty label being edited keeps a pill one line high and a short word wide on
  /// its label point, as a new label starts with. A title wrapped onto two lines is edited on
  /// its first, whole, and its second line is not drawn. Nothing else moves.
  func showing(textEditor: SceneTextEditor?) -> DiagramScene {
    var scene = self
    scene.textEditor = textEditor
    guard let editor = textEditor, !editor.allowsLineBreaks else {
      return scene
    }

    scene.bounds = scene.bounds?.union(editor.frame) ?? editor.frame
    if let index = scene.shapes.firstIndex(where: { $0.id == editor.item }) {
      scene.shapes[index].texts = Self.whole(
        Self.asTyped(Self.firstLine(of: scene.shapes[index].texts, for: editor), for: editor),
        for: editor,
      )
      if editor.text.isEmpty, scene.shapes[index].form == .textOnly {
        scene.shapes[index].frame = scene.shapes[index].frame.union(editor.frame)
      }
    }
    if let index = scene.connectors.firstIndex(where: { $0.id == editor.item }) {
      if let texts = scene.connectors[index].label?.texts {
        scene.connectors[index].label?.texts = Self.whole(texts, for: editor)
      } else if editor.text.isEmpty {
        let pill = Self.blankLabel(on: scene.connectors[index].labelPoint, for: editor)
        scene.connectors[index].label = pill
        scene.bounds = scene.bounds?.union(pill.frame) ?? pill.frame
      }
    }
    return scene
  }

  /// The control for the edit, over the item's text in this scene, which shows the diagram as
  /// the edit has it: holding the text as it is now; none with no edit, or when the scene has
  /// no such item. A one-line text's is the line the painter draws it on, as wide as the whole
  /// text, from the left edge of its first glyph: a centred text's about its frame's middle, a
  /// left-aligned one's from its frame's left edge. An empty one's is a blank line from where
  /// the first glyph would go, never empty: a box's title's from the middle of the room inside
  /// its padding to half a short word right of it, or a short word wide beside the icon when
  /// it has one, at the height of the title above any subtitle; a group's on its title's blank
  /// line above its frame; a connector's from its label point to half a short word right of
  /// it, inside the pill it keeps while edited. A note's is its
  /// card inside its padding, its lines the note's line gap apart. Line heights come from the
  /// measurer, so an empty text has a control one line high. A shape's title the scene draws
  /// otherwise than the edit holds it, as when the diagram's rules refuse the typed text, has
  /// its control from where the drawn title's first glyph is, so an emptied text's caret stands
  /// where the first glyph was.
  func textEditor(
    for edit: TextEdit?,
    measurer: some TextMeasuring,
  ) -> SceneTextEditor? {
    guard let edit else {
      return nil
    }

    switch edit.part {
    case .shapeTitle:
      return shapes.first { $0.id == edit.item }.map { shape in
        Self.titleEditor(of: shape, text: edit.text, measurer: measurer)
      }
    case .noteText:
      return notes.first { $0.id == edit.item }.map { note in
        SceneTextEditor(
          item: note.id,
          frame: note.frame.insetBy(
            horizontal: NoteMetrics.padding.horizontal,
            vertical: NoteMetrics.padding.vertical,
          ),
          text: edit.text,
          role: .note,
          allowsLineBreaks: true,
          lineGap: NoteMetrics.lineGap,
        )
      }
    case .connectorLabel:
      return connectors.first { $0.id == edit.item }.map { connector in
        Self.labelEditor(of: connector, text: edit.text, measurer: measurer)
      }
    }
  }

  /// Every text the painter draws: every shape's, then every connector label's, then every
  /// note's.
  var paintedTexts: [SceneText] {
    shapes.flatMap(\.texts)
      + connectors.flatMap { connector in
        connector.label?.texts ?? []
      }
      + notes.flatMap(\.texts)
  }
}

extension DiagramScene {
  /// The control over a shape's title.
  private static func titleEditor(
    of shape: SceneShape,
    text: String,
    measurer: some TextMeasuring,
  ) -> SceneTextEditor {
    let role: TextRole = shape.form == .frame ? .frameTitle : .title
    let size = measurer.size(of: text, role: role)
    let width = text.isEmpty ? ShapeMetrics.blankLineWidth : size.width
    let line = shape.texts.first { $0.role == role }.map { drawn in
      drawn.text == text
        ? Self.line(of: drawn, width: width, height: size.height)
        : Self.line(from: drawn, width: width, height: size.height)
    } ?? emptyTitleLine(of: shape, height: size.height)

    return SceneTextEditor(
      item: shape.id,
      frame: line,
      text: text,
      role: role,
      allowsLineBreaks: false,
      lineGap: 0,
    )
  }

  /// A box's empty title's blank line, one line high, from where its first glyph would go:
  /// a short word wide beside the icon, else half a short word from the middle, each kept to
  /// the room inside the padding.
  private static func emptyTitleLine(
    of shape: SceneShape,
    height: Double,
  ) -> Rect {
    let frame = shape.frame
    let below = shape.texts.filter { $0.role == .subtitle }.map(\.frame.size)
    let stack = ShapeMetrics.stackHeight(of: [Size(width: 0, height: height)] + below)
    let right = frame.maxX - ShapeMetrics.padding
    let left = shape.icon.map { icon in
      icon.frame.maxX + ShapeMetrics.iconGap
    } ?? frame.center.x
    let width = shape.icon == nil ? ShapeMetrics.blankLineWidth / 2 : ShapeMetrics.blankLineWidth
    return Rect(
      x: left,
      y: frame.center.y - stack / 2,
      width: max(min(width, right - left), 0),
      height: height,
    )
  }

  /// The control over a connector's label, or on its label point when it has none.
  private static func labelEditor(
    of connector: SceneConnector,
    text: String,
    measurer: some TextMeasuring,
  ) -> SceneTextEditor {
    let size = measurer.size(of: text, role: .connectorLabel)
    let point = connector.labelPoint
    let line = connector.label?.texts.first { $0.role == .connectorLabel }.map { drawn in
      Self.line(of: drawn, width: size.width, height: size.height)
    } ?? Rect(
      x: point.x,
      y: point.y - size.height / 2,
      width: ShapeMetrics.blankLineWidth / 2,
      height: size.height,
    )

    return SceneTextEditor(
      item: connector.id,
      frame: line,
      text: text,
      role: .connectorLabel,
      allowsLineBreaks: false,
      lineGap: 0,
    )
  }

  /// The pill an empty label keeps while it is edited: one blank line, a short word wide and
  /// as high as the editor's, centred on the label point, with the label's padding round it.
  private static func blankLabel(
    on point: Point,
    for editor: SceneTextEditor,
  ) -> SceneLabel {
    let padding = ConnectorMetrics.labelPadding
    let line = Rect(
      x: point.x - ShapeMetrics.blankLineWidth / 2,
      y: editor.frame.minY,
      width: ShapeMetrics.blankLineWidth,
      height: editor.frame.size.height,
    )
    let frame = line.insetBy(horizontal: -padding.horizontal, vertical: -padding.vertical)

    return SceneLabel(
      frame: frame,
      cornerRadius: min(frame.size.height / 2, ConnectorMetrics.labelCornerRadius),
      texts: [
        SceneText(
          text: "",
          role: .connectorLabel,
          frame: line,
          isCentered: true,
          isStruckThrough: false,
        ),
      ],
    )
  }

  /// The line a one-line text is drawn on, as wide as the given width and one line high about
  /// its frame's middle: about the frame's middle when it is centred, else from its left edge.
  private static func line(
    of text: SceneText,
    width: Double,
    height: Double,
  ) -> Rect {
    Rect(
      x: text.isCentered ? text.frame.center.x - width / 2 : text.frame.minX,
      y: text.frame.center.y - height / 2,
      width: width,
      height: height,
    )
  }

  /// The line from the first glyph of a drawn text, the left edge of its frame, which is never
  /// wider than its words, as wide as the given width and one line high about the drawn text's
  /// middle.
  private static func line(
    from drawn: SceneText,
    width: Double,
    height: Double,
  ) -> Rect {
    Rect(x: drawn.frame.minX, y: drawn.frame.center.y - height / 2, width: width, height: height)
  }

  /// The texts with only the first in the editor's role kept, so a wrapped title is edited on
  /// one line.
  private static func firstLine(
    of texts: [SceneText],
    for editor: SceneTextEditor,
  ) -> [SceneText] {
    guard let first = texts.firstIndex(where: { $0.role == editor.role }) else {
      return texts
    }

    return texts.enumerated().filter { index, text in
      index <= first || text.role != editor.role
    }
    .map(\.element)
  }

  /// The texts with the one in the editor's role holding the editor's text on the editor's
  /// line, where it holds another.
  private static func asTyped(
    _ texts: [SceneText],
    for editor: SceneTextEditor,
  ) -> [SceneText] {
    texts.map { text in
      guard text.role == editor.role, text.text != editor.text else {
        return text
      }

      var typed = text
      typed.text = editor.text
      typed.frame = Rect(
        x: editor.frame.minX,
        y: text.frame.minY,
        width: editor.frame.size.width,
        height: text.frame.size.height,
      )
      return typed
    }
  }

  /// The texts with the one the editor holds made as wide as its line where it is narrower,
  /// so it is drawn whole.
  private static func whole(
    _ texts: [SceneText],
    for editor: SceneTextEditor,
  ) -> [SceneText] {
    texts.map { text in
      guard text.role == editor.role, text.frame.size.width < editor.frame.size.width else {
        return text
      }

      var whole = text
      whole.frame = Rect(
        x: editor.frame.minX,
        y: text.frame.minY,
        width: editor.frame.size.width,
        height: text.frame.size.height,
      )
      return whole
    }
  }
}

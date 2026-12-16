import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import CoreGraphics
import Testing

struct ScenePainterTextEditorTests {
  /// Which item's text a field is over.
  enum Edited: CaseIterable, CustomTestStringConvertible {
    case title
    case note
    case label

    var testDescription: String {
      switch self {
      case .title: "a box's title"
      case .note: "a note's text"
      case .label: "an arrow's label"
      }
    }
  }

  /// A box `a` with a title and a subtitle, an arrow `c` with a label and a subtitle, and a
  /// note `n` of two lines.
  static func scene() throws -> DiagramScene {
    try DiagramScene(
      shapes: [shape()],
      connectors: [connector()],
      notes: [note()],
      bounds: Rect(x: 0, y: 0, width: 400, height: 150),
    )
  }

  /// One line of text, centred unless it says not.
  private static func text(
    _ text: String,
    role: TextRole,
    frame: Rect,
    isCentered: Bool = true,
  ) -> SceneText {
    SceneText(
      text: text,
      role: role,
      frame: frame,
      isCentered: isCentered,
      isStruckThrough: false,
    )
  }

  private static func shape() throws -> SceneShape {
    var shape = try SceneSample.shape(
      frame: Rect(x: 0, y: 0, width: 160, height: 60),
      fill: SceneSample.blue,
    )
    shape.texts = [
      text("Orders", role: .title, frame: Rect(x: 20, y: 12, width: 120, height: 16)),
      text("Kept", role: .subtitle, frame: Rect(x: 20, y: 32, width: 120, height: 14)),
    ]
    return shape
  }

  private static func connector() throws -> SceneConnector {
    try SceneSample.connector(
      points: [Point(x: 200, y: 30), Point(x: 400, y: 30)],
      line: SceneSample.line(width: 2),
      label: SceneLabel(
        frame: Rect(x: 270, y: 14, width: 60, height: 32),
        cornerRadius: 9,
        texts: [
          text("calls", role: .connectorLabel, frame: Rect(x: 277, y: 16, width: 46, height: 13)),
          text(
            "under",
            role: .connectorSubtitle,
            frame: Rect(x: 277, y: 31, width: 46, height: 12),
          ),
        ],
      ),
    )
  }

  private static func note() throws -> SceneNote {
    try SceneSample.note(
      frame: Rect(x: 0, y: 100, width: 220, height: 50),
      texts: [
        text(
          "first line",
          role: .note,
          frame: Rect(x: 11, y: 109, width: 198, height: 15),
          isCentered: false,
        ),
        text(
          "second",
          role: .note,
          frame: Rect(x: 11, y: 126, width: 198, height: 15),
          isCentered: false,
        ),
      ],
    )
  }

  /// The editor over the edited text of `scene()`.
  static func editor(_ edited: Edited) throws -> SceneTextEditor {
    switch edited {
    case .title:
      try SceneTextEditor(
        item: ItemIdentifier(validating: "a"),
        frame: Rect(x: 12, y: 12, width: 136, height: 16),
        text: "Orders",
        role: .title,
        allowsLineBreaks: false,
        lineGap: 0,
      )
    case .note:
      try SceneTextEditor(
        item: ItemIdentifier(validating: "n"),
        frame: Rect(x: 11, y: 109, width: 198, height: 32),
        text: "first line\nsecond",
        role: .note,
        allowsLineBreaks: true,
        lineGap: 2,
      )
    case .label:
      try SceneTextEditor(
        item: ItemIdentifier(validating: "c"),
        frame: Rect(x: 270, y: 14, width: 60, height: 32),
        text: "calls",
        role: .connectorLabel,
        allowsLineBreaks: false,
        lineGap: 0,
      )
    }
  }

  private static func painted(_ scene: DiagramScene) throws -> Bitmap {
    var bitmap = Bitmap(width: 460, height: 200)
    try bitmap.drawFlipped { context in
      context.translateBy(x: 20, y: 20)
      ScenePainter(appearance: .light).paint(scene, in: context)
    }
    return bitmap
  }

  @Test(arguments: Edited.allCases)
  func `a scene with an editor paints exactly as the same scene without one, its text included`(
    edited: Edited,
  ) throws {
    let plain = try Self.painted(Self.scene())
    let editing = try Self.painted(Self.scene().showing(textEditor: Self.editor(edited)))

    let isPlain = editing.bytes == plain.bytes
    #expect(isPlain)
  }

  @Test(arguments: Edited.allCases)
  func `a scene whose editor has gone paints as before`(edited: Edited) throws {
    let plain = try Self.painted(Self.scene())
    let cleared = try Self.painted(
      Self.scene().showing(textEditor: Self.editor(edited)).showing(textEditor: nil),
    )

    let isPlain = cleared.bytes == plain.bytes
    #expect(isPlain)
  }
}

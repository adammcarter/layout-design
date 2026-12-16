import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// Box titles laid out with the real fonts the painter draws them in.
struct TitleWrappingTests {
  /// The widest a title is drawn on one line before it wraps.
  private static let wrapWidth = 136.0
  private static let ellipsis: Character = "\u{2026}"
  private let measurer = CoreTextMeasurer()

  static let longTitles = [
    "Orders reconciliation and settlement svc",
    "Supercalifragilisticexpialidociousnessmeasuredagain",
    String(repeating: "\u{1F469}\u{200D}\u{1F469}\u{200D}\u{1F467}\u{200D}\u{1F466}", count: 30),
    String(repeating: "\u{6F22}\u{5B57}\u{4EEE}\u{540D}", count: 8),
    "A title so long that it could never fit on two lines of a box, however its words fall",
  ]

  /// The one box an unsized, placed rectangle with the title becomes in the scene.
  private func box(titled title: String) throws -> SceneShape {
    let shape = try DiagramShape(
      id: ItemIdentifier(validating: "a"),
      form: .rectangle,
      title: title,
      subtitle: "",
      detail: "",
      icon: nil,
      fill: nil,
      outline: DiagramStroke(
        color: DiagramColor(red: 0, green: 0, blue: 0, opacity: 1),
        width: 1,
        pattern: .solid,
      ),
      cornerRadius: 12,
      badge: nil,
      isCrossedOut: false,
      container: nil,
      position: DiagramPosition(point: .zero, isPlacedByPerson: true),
      size: nil,
      presetName: nil,
    )
    let diagram = try Diagram(
      title: "Names",
      direction: .down,
      shapes: [shape],
      connectors: [],
      notes: [],
    )
    return try #require(DiagramScene(diagram: diagram, measurer: measurer).shapes.first)
  }

  /// The title's lines as the box draws them.
  private func titleLines(of title: String) throws -> [SceneText] {
    try box(titled: title).texts.filter { text in
      text.role == .title
    }
  }

  @Test(arguments: longTitles)
  func `a long title is drawn on two lines, each whole within the wrap width`(
    title: String,
  ) throws {
    let titles = try titleLines(of: title)

    #expect(titles.count == 2)
    for line in titles {
      let width = measurer.size(of: line.text, role: .title).width
      #expect(width <= Self.wrapWidth + 0.5, "\(line.text)")
      #expect(width <= line.frame.size.width + 0.5, "\(line.text)")
    }
  }

  @Test(arguments: longTitles)
  func `no line breaks a character apart between its two lines`(title: String) throws {
    let titles = try titleLines(of: title)

    try #require(titles.count == 2)
    let drawn = titles.flatMap { line in
      Array(line.text)
    }
    .filter { character in
      character != Self.ellipsis && !character.isWhitespace
    }
    let written = title.filter { character in
      !character.isWhitespace
    }
    #expect(Array(written).starts(with: Array(drawn)))
  }

  @Test
  func `a title too long for two lines ends with an ellipsis`() throws {
    let titles = try titleLines(of: Self.longTitles[4])

    #expect(titles.count == 2)
    #expect(titles.last?.text.last == Self.ellipsis)
  }

  @Test
  func `a title that fits two lines is drawn whole`() throws {
    let title = "Card and bank payment service"
    let width = measurer.size(of: title, role: .title).width
    try #require(width > Self.wrapWidth)
    try #require(width < Self.wrapWidth * 2 - 60)

    let titles = try titleLines(of: title)

    #expect(titles.count == 2)
    #expect(titles.map(\.text).joined(separator: " ") == title)
  }

  @Test(arguments: ["Orders", "Checkout service", "Payment gateway"])
  func `an ordinary name keeps the one line and the size it has always had`(
    title: String,
  ) throws {
    let width = measurer.size(of: title, role: .title).width

    let box = try box(titled: title)

    #expect(box.texts.map(\.text) == [title])
    #expect(box.frame.size == Size(width: max(120, 12 + width + 12), height: 44))
  }
}

import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import CoreGraphics
import Testing

/// An item painted at a look, cross-faded, or leaving, is painted in layers no larger than what
/// it paints reaches, so a change of many items stays cheap; and no pixel of it is lost to that,
/// faint ones included: thick lines, open heads mitred at their tips, a note's shadow and pin, a
/// group's title capsule, a badge, a card's picture, at its own size and shrunk. Each is compared
/// with the same item painted plainly in one layer of the test's own, which no area bounds.
struct ScenePainterLayerAreaTests {
  /// How each item is put through the painter.
  enum Way: String, CaseIterable, Sendable {
    case look
    case shrunk
    case crossFade
    case leaving
  }

  /// One item in a scene of its own, by what it is.
  struct Item: Sendable, CustomTestStringConvertible {
    let name: String
    let id: String
    let centre: Point
    var hasPicture = false
    let scene: @Sendable () throws -> DiagramScene

    var testDescription: String {
      name
    }
  }

  private static func identifier(_ name: String) throws -> ItemIdentifier {
    try ItemIdentifier(validating: name)
  }

  private static func text(
    _ words: String,
    role: TextRole,
    at frame: Rect,
  ) -> SceneText {
    SceneText(text: words, role: role, frame: frame, isCentered: true, isStruckThrough: false)
  }

  /// A head of the kind with its tip at the point, pointing away from the other: 12 long and 12
  /// across, so an open one stroked thick mitres far past its tip.
  private static func head(
    _ kind: ConnectorHead,
    at tip: Point,
    from other: Point,
  ) -> SceneHead {
    let length = hypot(tip.x - other.x, tip.y - other.y)
    let along = (x: (tip.x - other.x) / length, y: (tip.y - other.y) / length)
    let back = Point(x: tip.x - along.x * 12, y: tip.y - along.y * 12)
    return SceneHead(
      head: kind,
      tip: tip,
      leftCorner: Point(x: back.x - along.y * 6, y: back.y + along.x * 6),
      rightCorner: Point(x: back.x + along.y * 6, y: back.y - along.x * 6),
    )
  }

  private static let route = [Point(x: 200, y: 200), Point(x: 380, y: 200), Point(x: 380, y: 380)]

  private static func connector(
    width: Double,
    heads kind: ConnectorHead,
  ) -> Item {
    Item(
      name: "a connector \(Int(width)) wide with \(kind) heads",
      id: "c",
      centre: Point(x: 290, y: 290),
    ) {
      var connector = try SceneSample.connector(
        points: route,
        line: SceneSample.line(width: width),
        endHead: head(kind, at: route[2], from: route[1]),
      )
      connector.startHead = head(kind, at: route[0], from: route[1])
      return SceneSample.scene([], connectors: [connector])
    }
  }

  static let items: [Item] = [1.0, 10, 30].flatMap { width in
    [ConnectorHead.open, .filled].map { kind in
      connector(width: width, heads: kind)
    }
  } + [
    Item(name: "a connector with a label and a badge", id: "c", centre: Point(x: 290, y: 290)) {
      let label = Rect(x: 260, y: 188, width: 70, height: 24)
      let connector = try SceneSample.connector(
        points: route,
        line: SceneSample.line(width: 2),
        label: SceneLabel(
          frame: label,
          cornerRadius: 12,
          texts: [text(
            "calls",
            role: .connectorLabel,
            at: label.insetBy(horizontal: 6, vertical: 4),
          )],
        ),
        badge: SceneBadge(
          text: "3",
          color: SceneSample.blue,
          frame: Rect(x: 334, y: 190, width: 22, height: 18),
        ),
      )
      return SceneSample.scene([], connectors: [connector])
    },
    Item(name: "a note with its shadow and pin", id: "n", centre: Point(x: 280, y: 230)) {
      let note = try SceneSample.note(
        frame: Rect(x: 200, y: 200, width: 160, height: 60),
        texts: [text(
          "Remember this",
          role: .note,
          at: Rect(x: 210, y: 210, width: 140, height: 18),
        )],
        // The pin starts clear of the card: where they touch, a cross-fade blends each on its
        // own, a level or two from one layer of both, which is no loss.
        pin: ScenePin(start: Point(x: 280, y: 268), end: Point(x: 330, y: 400)),
      )
      return SceneSample.scene([], notes: [note])
    },
    Item(name: "a group with its title", id: "g", centre: Point(x: 300, y: 280)) {
      var group = try SceneSample.shape(
        "g",
        form: .frame,
        frame: Rect(x: 200, y: 200, width: 200, height: 160),
        outline: SceneSample.line(width: 3),
      )
      group.texts = [text(
        "Payments",
        role: .frameTitle,
        at: Rect(x: 212, y: 192, width: 70, height: 16),
      )]
      return SceneSample.scene([group])
    },
    Item(name: "a box with a badge and a wide title", id: "a", centre: Point(x: 280, y: 240)) {
      var box = try SceneSample.shape(
        "a",
        frame: Rect(x: 220, y: 210, width: 120, height: 60),
        outline: SceneSample.line(width: 6),
      )
      box.badge = SceneBadge(
        text: "12",
        color: SceneSample.blue,
        frame: Rect(x: 326, y: 198, width: 26, height: 18),
      )
      box.texts = [text(
        "A title wider than its box",
        role: .title,
        at: Rect(x: 180, y: 230, width: 200, height: 20),
      )]
      return SceneSample.scene([box])
    },
    Item(
      name: "a card with its picture",
      id: "f",
      centre: Point(x: 300, y: 270),
      hasPicture: true,
    ) {
      var scene = SceneSample.scene([])
      scene.figures = try [SceneFigure(
        id: identifier("f"),
        frame: Rect(x: 200, y: 200, width: 200, height: 140),
        pictureFrame: Rect(x: 210, y: 230, width: 180, height: 100),
        title: text("Flow", role: .title, at: Rect(x: 210, y: 206, width: 180, height: 18)),
      )]
      return scene
    },
  ]

  private static func painted(_ body: (CGContext) throws -> Void) throws -> Bitmap {
    var bitmap = Bitmap(width: 600, height: 600)
    try bitmap.drawFlipped(body)
    return bitmap
  }

  @Test(arguments: items, Way.allCases)
  func `an item in its layers loses no pixel, however faint, to the area they cover`(
    item: Item,
    way: Way,
  ) throws {
    let scene = try item.scene()
    let id = try Self.identifier(item.id)
    let pictures = try item.hasPicture
      ? [id: FigurePicture.drawn(FigurePDF.halves(width: 90, height: 50))]
      : [:]
    let painter = ScenePainter(appearance: .light)
    let scale = way == .shrunk || way == .leaving ? 0.92 : 1
    let look = ItemLook(opacity: 1, scale: scale)

    let whole = try Self.painted { context in
      context.translateBy(x: item.centre.x, y: item.centre.y)
      context.scaleBy(x: scale, y: scale)
      context.translateBy(x: -item.centre.x, y: -item.centre.y)
      context.beginTransparencyLayer(auxiliaryInfo: nil)
      painter.paint(scene, in: context, pictures: pictures)
      context.endTransparencyLayer()
    }
    let layered = try Self.painted { context in
      switch way {
      case .look,
           .shrunk:
        painter.paint(scene, in: context, looks: [id: look], pictures: pictures)
      case .crossFade:
        painter.paint(
          scene,
          in: context,
          pictures: pictures,
          changing: ChangingLooks(before: scene, pictures: pictures, progress: [id: 0.5]),
        )
      case .leaving:
        painter.paintLeaving(scene, in: context, looks: [id: look], pictures: pictures)
      }
    }

    try #require(whole.paintedCount(in: CGRect(x: 0, y: 0, width: 600, height: 600)) > 0)
    var differing: [(at: CGPoint, pixels: (whole: Pixel, layered: Pixel))] = []
    for y in 0 ..< 600 {
      for x in 0 ..< 600 where !layered.pixel(x: x, y: y).isClose(
        to: whole.pixel(x: x, y: y),
        allowance: 1,
      ) {
        differing.append((
          CGPoint(x: x, y: y),
          (whole.pixel(x: x, y: y), layered.pixel(x: x, y: y))
        ))
      }
    }
    #expect(
      differing.isEmpty,
      "\(differing.count) pixels, first \(String(describing: differing.first))",
    )
  }

  @Test(arguments: [1.0, 4])
  func `a note's shadow, however faint, is wholly in the note's layer`(scale: Double) throws {
    let note = try SceneSample.note(frame: Rect(x: 30, y: 30, width: 80, height: 40))
    let scene = SceneSample.scene([], notes: [note])
    let painter = ScenePainter(appearance: .light)
    let look = try [Self.identifier("n"): ItemLook(opacity: 1, scale: 1)]

    let whole = try Self.painted { context in
      context.scaleBy(x: scale, y: scale)
      context.beginTransparencyLayer(auxiliaryInfo: nil)
      painter.paint(scene, in: context)
      context.endTransparencyLayer()
    }
    let layered = try Self.painted { context in
      context.scaleBy(x: scale, y: scale)
      painter.paint(scene, in: context, looks: look)
    }

    let card = CGRect(x: 30 * scale, y: 30 * scale, width: 80 * scale, height: 40 * scale)
    var lost = 0
    for y in 0 ..< 600 {
      for x in 0 ..< 600 where !card.contains(CGPoint(x: x, y: y)) {
        if layered.pixel(x: x, y: y) != whole.pixel(x: x, y: y) {
          lost += 1
        }
      }
    }
    try #require(whole.paintedCount(in: CGRect(x: 0, y: 0, width: 600, height: 600)) > 0)
    #expect(lost == 0)
  }
}

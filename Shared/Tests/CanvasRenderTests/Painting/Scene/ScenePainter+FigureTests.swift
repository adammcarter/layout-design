import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import CoreGraphics
import Testing

/// A figure's card: its picture drawn, failed or pending, its title, its ring, and where it sits in
/// the paint order.
struct ScenePainterFigureTests {
  private static let painter = ScenePainter(appearance: .light)
  private static let card = Pixel(painter.canvasColor)
  private static let red = Pixel(red: 255, green: 0, blue: 0, alpha: 255)
  private static let blue = Pixel(red: 0, green: 0, blue: 255, alpha: 255)
  private static let paper = Pixel(red: 255, green: 242, blue: 179, alpha: 255)

  /// A figure `f` whose card is 100 square at (10, 10), its picture 80 square at (20, 20).
  private static func figure(
    title: SceneText? = nil,
    isSelected: Bool = false,
  ) throws -> SceneFigure {
    try SceneFigure(
      id: ItemIdentifier(validating: "f"),
      frame: Rect(x: 10, y: 10, width: 100, height: 100),
      pictureFrame: Rect(x: 20, y: 20, width: 80, height: 80),
      title: title,
      isSelected: isSelected,
    )
  }

  /// The scene painted into a bitmap 120 square, at the scale, with the pictures and looks.
  private static func painted(
    _ scene: DiagramScene,
    picture: FigurePicture? = nil,
    looks: [ItemIdentifier: ItemLook] = [:],
    scale: Double = 1,
  ) throws -> Bitmap {
    let side = Int(120 * scale)
    var bitmap = Bitmap(width: side, height: side)
    let identifier = try ItemIdentifier(validating: "f")
    try bitmap.drawFlipped { context in
      context.scaleBy(x: scale, y: scale)
      painter.paint(
        scene,
        in: context,
        looks: looks,
        pictures: picture.map { [identifier: $0] } ?? [:],
      )
    }
    return bitmap
  }

  private static func scene(
    _ figure: SceneFigure,
    connectors: [SceneConnector] = [],
    notes: [SceneNote] = [],
  ) -> DiagramScene {
    DiagramScene(
      shapes: [],
      connectors: connectors,
      notes: notes,
      figures: [figure],
      bounds: figure.frame,
    )
  }

  /// How many pixels in the rectangle, at the scale, differ from the card's colour by more than the
  /// allowance.
  private static func inked(
    _ bitmap: Bitmap,
    in rect: Rect,
    scale: Double = 1,
    allowance: Int = 40,
  ) -> Int {
    var count = 0
    for y in Int(rect.minY * scale) ..< Int(rect.maxY * scale) {
      for x in Int(rect.minX * scale) ..< Int(rect.maxX * scale)
        where !bitmap.pixel(x: x, y: y).isClose(to: card, allowance: allowance)
      {
        count += 1
      }
    }
    return count
  }

  @Test
  func `a drawn picture is fitted whole in the picture area and centred, with card around it`(
  ) throws {
    let picture = try FigurePicture.drawn(FigurePDF.solid(width: 100, height: 50))

    let bitmap = try Self.painted(Self.scene(Self.figure()), picture: picture)

    #expect(bitmap.pixel(x: 60, y: 60).isClose(to: Self.red, allowance: 10))
    #expect(bitmap.pixel(x: 22, y: 42).isClose(to: Self.red, allowance: 10))
    #expect(bitmap.pixel(x: 98, y: 78).isClose(to: Self.red, allowance: 10))
    #expect(bitmap.pixel(x: 60, y: 30).isClose(to: Self.card))
    #expect(bitmap.pixel(x: 60, y: 90).isClose(to: Self.card))
  }

  @Test
  func `a drawn picture keeps the page's own top at the top`() throws {
    let picture = try FigurePicture.drawn(FigurePDF.halves(width: 80, height: 80))

    let bitmap = try Self.painted(Self.scene(Self.figure()), picture: picture)

    #expect(bitmap.pixel(x: 60, y: 30).isClose(to: Self.blue, allowance: 10))
    #expect(bitmap.pixel(x: 60, y: 90).isClose(to: Self.red, allowance: 10))
  }

  @Test
  func `a page whose box is not at the origin, larger than the area, still sits whole in it`(
  ) throws {
    let picture = try FigurePicture.drawn(
      FigurePDF.solid(width: 50, height: 400, origin: CGPoint(x: 300, y: -70)),
    )

    let bitmap = try Self.painted(Self.scene(Self.figure()), picture: picture)

    #expect(bitmap.pixel(x: 60, y: 21).isClose(to: Self.red, allowance: 10))
    #expect(bitmap.pixel(x: 60, y: 98).isClose(to: Self.red, allowance: 10))
    #expect(bitmap.pixel(x: 52, y: 60).isClose(to: Self.card))
    #expect(bitmap.pixel(x: 68, y: 60).isClose(to: Self.card))
  }

  @Test
  func `a drawn picture stays sharp at any scale: a thin line covers less of the area at 4`(
  ) throws {
    let picture = try FigurePicture.drawn(FigurePDF.diagonal(side: 100))
    let area = Rect(x: 20, y: 20, width: 80, height: 80)

    let one = try Self.painted(Self.scene(Self.figure()), picture: picture, scale: 1)
    let four = try Self.painted(Self.scene(Self.figure()), picture: picture, scale: 4)

    let coverOne = Double(Self.inked(one, in: area)) / (80 * 80)
    let coverFour = Double(Self.inked(four, in: area, scale: 4)) / (320 * 320)
    #expect(coverOne > 0)
    #expect(coverFour > 0)
    #expect(coverFour < coverOne * 0.7)
  }

  @Test(arguments: ["Parse error on line 3", String(repeating: "Unexpected token. ", count: 30)])
  func `a failed picture shows its message in the area, cut to it`(message: String) throws {
    let bitmap = try Self.painted(Self.scene(Self.figure()), picture: .failed(message))

    #expect(Self.inked(bitmap, in: Rect(x: 20, y: 20, width: 80, height: 80)) > 20)
    #expect(Self.inked(bitmap, in: Rect(x: 20, y: 101, width: 80, height: 7)) == 0)
    #expect(Self.inked(bitmap, in: Rect(x: 12, y: 20, width: 6, height: 80)) == 0)
  }

  @Test
  func `a long failed message wraps onto more than one line`() throws {
    let message = String(repeating: "Unexpected token. ", count: 30)

    let bitmap = try Self.painted(Self.scene(Self.figure()), picture: .failed(message))

    let rows = (20 ..< 100).filter { row in
      Self.inked(bitmap, in: Rect(x: 20, y: Double(row), width: 80, height: 1)) > 0
    }
    let span = (rows.max() ?? 0) - (rows.min() ?? 0)
    #expect(span > 30)
  }

  @Test(arguments: [true, false])
  func `a pending picture, or none, leaves the area empty card`(isHandedIn: Bool) throws {
    let bitmap = try Self.painted(
      Self.scene(Self.figure()),
      picture: isHandedIn ? .pending : nil,
    )

    #expect(Self.inked(bitmap, in: Rect(x: 14, y: 14, width: 92, height: 92), allowance: 2) == 0)
  }

  @Test
  func `a card has a hairline round it and nothing outside it, no shadow`() throws {
    let bitmap = try Self.painted(Self.scene(Self.figure()), picture: .pending)

    #expect(!bitmap.pixel(x: 60, y: 10).isClose(to: Self.card))
    #expect(!bitmap.pixel(x: 10, y: 60).isClose(to: Self.card))
    let outside = [
      Rect(x: 0, y: 0, width: 120, height: 10),
      Rect(x: 0, y: 110, width: 120, height: 10),
      Rect(x: 0, y: 0, width: 10, height: 120),
      Rect(x: 110, y: 0, width: 10, height: 120),
    ]
    #expect(outside.allSatisfy { bitmap.paintedCount(in: $0.cgRect) == 0 })
  }

  @Test
  func `a titled card draws its title in the strip on top`() throws {
    let title = SceneText(
      text: "Checkout flow",
      role: .subtitle,
      frame: Rect(x: 22, y: 14, width: 76, height: 16),
      isCentered: false,
      isStruckThrough: false,
    )

    let bitmap = try Self.painted(Self.scene(Self.figure(title: title)), picture: .pending)

    #expect(Self.inked(bitmap, in: Rect(x: 22, y: 14, width: 76, height: 16), allowance: 30) > 10)
  }

  @Test
  func `a figure at no opacity is left out, picture and all`() throws {
    let picture = try FigurePicture.drawn(FigurePDF.solid(width: 80, height: 80))
    let look = ItemLook(opacity: 0, scale: 1)

    let bitmap = try Self.painted(
      Self.scene(Self.figure()),
      picture: picture,
      looks: [ItemIdentifier(validating: "f"): look],
    )

    #expect(bitmap.paintedCount(in: CGRect(x: 0, y: 0, width: 120, height: 120)) == 0)
  }

  @Test
  func `a card covers a connector's line and label under it, and a note covers the card`(
  ) throws {
    let line = try SceneSample.connector(
      points: [Point(x: 0, y: 60), Point(x: 120, y: 60)],
      line: SceneSample.line(width: 4),
      label: SceneLabel(
        frame: Rect(x: 30, y: 30, width: 40, height: 16),
        cornerRadius: 8,
        texts: [
          SceneText(
            text: "WWWW",
            role: .connectorLabel,
            frame: Rect(x: 32, y: 30, width: 36, height: 16),
            isCentered: true,
            isStruckThrough: false,
          ),
        ],
      ),
    )
    let note = try SceneSample.note(frame: Rect(x: 70, y: 70, width: 30, height: 30))

    let bitmap = try Self.painted(
      Self.scene(Self.figure(), connectors: [line], notes: [note]),
      picture: .pending,
    )

    #expect(bitmap.pixel(x: 4, y: 60).isClose(to: Self.red))
    #expect(bitmap.pixel(x: 40, y: 60).isClose(to: Self.card))
    #expect(Self.inked(bitmap, in: Rect(x: 30, y: 30, width: 40, height: 16), allowance: 2) == 0)
    #expect(bitmap.pixel(x: 85, y: 85).isClose(to: Self.paper))
  }

  @Test(arguments: [true, false])
  func `a selected card has a ring round it`(isSelected: Bool) throws {
    let bitmap = try Self.painted(
      Self.scene(Self.figure(isSelected: isSelected)),
      picture: .pending,
    )

    #expect((bitmap.pixel(x: 60, y: 6).alpha > 100) == isSelected)
  }
}

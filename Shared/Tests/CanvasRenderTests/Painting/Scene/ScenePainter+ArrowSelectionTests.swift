import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import CoreGraphics
import Testing

struct ScenePainterArrowSelectionTests {
  private static let accent = CGColor(srgbRed: 0, green: 0, blue: 1, alpha: 1)
  private static let red = Pixel(red: 255, green: 0, blue: 0, alpha: 255)

  /// A dashed red line 4 wide along y 50 from x 20 to x 180, with a filled head at its end.
  private static func dashedArrow(
    _ id: String = "c",
    alongY y: Double = 50,
  ) throws -> SceneConnector {
    try SceneSample.connector(
      id,
      points: [Point(x: 20, y: y), Point(x: 180, y: y)],
      line: SceneSample.line(width: 4, pattern: .dashed),
      endHead: SceneHead(
        head: .filled,
        tip: Point(x: 180, y: y),
        leftCorner: Point(x: 160, y: y - 10),
        rightCorner: Point(x: 160, y: y + 10),
      ),
    )
  }

  private static func painted(
    _ scene: DiagramScene,
    accent: CGColor? = accent,
    zoom: Double = 1,
    size: CGSize = CGSize(width: 200, height: 150),
  ) throws -> Bitmap {
    var bitmap = Bitmap(width: Int(size.width), height: Int(size.height))
    try bitmap.drawFlipped { context in
      ScenePainter(appearance: .light, accent: accent, zoom: zoom).paint(scene, in: context)
    }
    return bitmap
  }

  /// Which pixels of the bitmap are painted, row by row.
  private static func mask(of bitmap: Bitmap) -> [Bool] {
    (0 ..< 150).flatMap { y in
      (0 ..< 200).map { x in
        bitmap.pixel(x: x, y: y).alpha > 127
      }
    }
  }

  @Test
  func `a selected arrow's line and heads are painted in the accent colour, as wide and dashed`(
  ) throws {
    var arrow = try Self.dashedArrow()
    let plain = try Self.painted(SceneSample.scene([], connectors: [arrow]))
    arrow.isSelected = true
    let selected = try Self.painted(SceneSample.scene([], connectors: [arrow]))

    let dash = try #require((20 ..< 160).first { x in plain.pixel(x: x, y: 50) == Self.red })
    let gap = try #require((dash ..< 160).first { x in plain.pixel(x: x, y: 50).alpha == 0 })
    #expect(selected.pixel(x: dash, y: 50).isClose(to: Pixel(Self.accent)))
    #expect(selected.pixel(x: gap, y: 50).alpha == 0)
    #expect(plain.pixel(x: 170, y: 50) == Self.red)
    #expect(selected.pixel(x: 170, y: 50).isClose(to: Pixel(Self.accent)))
    #expect(Self.mask(of: selected) == Self.mask(of: plain))
  }

  @Test
  func `with no accent given, a selected arrow takes the colour of a selected box's ring`(
  ) throws {
    var arrow = try SceneSample.connector(
      points: [Point(x: 20, y: 100), Point(x: 180, y: 100)],
      line: SceneSample.line(width: 4),
    )
    arrow.isSelected = true
    var box = try SceneSample.shape(
      frame: Rect(x: 50, y: 20, width: 100, height: 40),
      fill: SceneSample.clear,
      hasBase: false,
    )
    box.isSelected = true

    let bitmap = try Self.painted(SceneSample.scene([box], connectors: [arrow]), accent: nil)

    // The box's ring runs 3 to 5 points right of its right edge, at x 150.
    let ring = bitmap.pixel(x: 154, y: 40)
    #expect(ring.alpha == 255)
    #expect(bitmap.pixel(x: 100, y: 100) == ring)
  }

  /// A selected arrow whose label's pill is 100 by 50 points on screen at the zoom, its
  /// top-left corner 50 points in from the top-left of a 200 by 150 bitmap; its line lies
  /// under the pill.
  private static func paintedLabelSelection(zoom: Double) throws -> Bitmap {
    var arrow = try SceneSample.connector(
      points: [Point(x: 10 / zoom, y: 25 / zoom), Point(x: 90 / zoom, y: 25 / zoom)],
      line: SceneSample.line(width: 1),
      label: SceneLabel(
        frame: Rect(x: 0, y: 0, width: 100 / zoom, height: 50 / zoom),
        cornerRadius: 0,
        texts: [],
      ),
    )
    arrow.isSelected = true
    var bitmap = Bitmap(width: 200, height: 150)
    try bitmap.drawFlipped { context in
      context.translateBy(x: 50, y: 50)
      context.scaleBy(x: zoom, y: zoom)
      ScenePainter(appearance: .light, accent: Self.accent, zoom: zoom)
        .paint(SceneSample.scene([], connectors: [arrow]), in: context)
    }
    return bitmap
  }

  /// Where the first run of painted pixels starts along the pixels, and how long it is.
  private static func firstRun(in pixels: [Pixel]) -> [Int] {
    let painted = pixels.map { pixel in
      pixel.alpha > 127
    }
    guard let start = painted.firstIndex(of: true) else {
      return []
    }

    return [start, painted[start...].prefix { $0 }.count]
  }

  @Test(arguments: [0.1, 4])
  func `a selected arrow's label has the ring, 2 points thick and 3 clear on screen`(
    zoom: Double,
  ) throws {
    let bitmap = try Self.paintedLabelSelection(zoom: zoom)

    let rightwards = (150 ..< 200).map { x in
      bitmap.pixel(x: x, y: 75)
    }
    let upwards = (0 ..< 50).reversed().map { y in
      bitmap.pixel(x: 100, y: y)
    }
    #expect(Self.firstRun(in: rightwards) == [3, 2])
    #expect(Self.firstRun(in: upwards) == [3, 2])
    let ring = bitmap.pixel(x: 153, y: 75)
    #expect(ring.isClose(to: Pixel(Self.accent)), "\(ring)")
  }

  @Test
  func `selecting one arrow leaves every pixel of another arrow as it was`() throws {
    let scene = try SceneSample.scene(
      [],
      connectors: [Self.dashedArrow("c", alongY: 30), Self.dashedArrow("d", alongY: 110)],
    )

    let plain = try Self.painted(scene)
    let selected = try Self.painted(scene.selecting([ItemIdentifier(validating: "c")]))

    let untouched = (90 ..< 150).allSatisfy { y in
      (0 ..< 200).allSatisfy { x in
        plain.pixel(x: x, y: y) == selected.pixel(x: x, y: y)
      }
    }
    let changed = (0 ..< 60).contains { y in
      (0 ..< 200).contains { x in
        plain.pixel(x: x, y: y) != selected.pixel(x: x, y: y)
      }
    }
    #expect(untouched)
    #expect(changed)
  }
}

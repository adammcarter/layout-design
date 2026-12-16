import CanvasRender
import CoreBehaviour
import CoreGeometry
import CoreGraphics
import Testing

struct ScenePainterSelectionBoxTests {
  private static let accent = CGColor(srgbRed: 0, green: 0, blue: 1, alpha: 1)

  /// The accent at 12%, as a premultiplied pixel.
  private static let tint = Pixel(red: 0, green: 0, blue: 31, alpha: 31)

  /// A selection box 100 by 50 points on screen at the zoom, its top-left corner 50 points in
  /// from the top-left of a 200 by 150 bitmap, over an empty scene.
  private static func paintedBox(
    zoom: Double,
    accent: CGColor?,
  ) throws -> Bitmap {
    let scene = DiagramScene(shapes: [], connectors: [], notes: [], bounds: nil)
      .showing(selectionBox: Rect(x: 0, y: 0, width: 100 / zoom, height: 50 / zoom))
    var bitmap = Bitmap(width: 200, height: 150)
    try bitmap.drawFlipped { context in
      context.translateBy(x: 50, y: 50)
      context.scaleBy(x: zoom, y: zoom)
      ScenePainter(appearance: .light, accent: accent, zoom: zoom).paint(scene, in: context)
    }
    return bitmap
  }

  /// An opaque red box from (0, 0) to (100, 50), selected, under a note's card from (20, 10)
  /// to (80, 40).
  private static func busyScene() throws -> DiagramScene {
    var shape = try SceneSample.shape(frame: Rect(x: 0, y: 0, width: 100, height: 50))
    shape.isSelected = true
    return try SceneSample.scene(
      [shape],
      notes: [SceneSample.note(frame: Rect(x: 20, y: 10, width: 60, height: 30))],
    )
  }

  private static func painted(_ scene: DiagramScene) throws -> Bitmap {
    var bitmap = Bitmap(width: 200, height: 150)
    try bitmap.drawFlipped { context in
      context.translateBy(x: 50, y: 50)
      ScenePainter(appearance: .light, accent: Self.accent).paint(scene, in: context)
    }
    return bitmap
  }

  @Test(arguments: [0.1, 1, 4])
  func `the box is a 1 point accent outline round a 12% accent fill on screen at any zoom`(
    zoom: Double,
  ) throws {
    let bitmap = try Self.paintedBox(zoom: zoom, accent: Self.accent)
    let outline = Pixel(Self.accent)

    for (x, y) in [(50, 75), (149, 75), (100, 50), (100, 99)] {
      let pixel = bitmap.pixel(x: x, y: y)
      #expect(pixel.isClose(to: outline), "(\(x), \(y)) is \(pixel)")
    }
    for (x, y) in [(51, 75), (148, 75), (100, 51), (100, 98), (100, 75)] {
      let pixel = bitmap.pixel(x: x, y: y)
      #expect(pixel.isClose(to: Self.tint), "(\(x), \(y)) is \(pixel)")
    }
    for (x, y) in [(49, 75), (150, 75), (100, 49), (100, 100)] {
      #expect(bitmap.pixel(x: x, y: y).alpha == 0, "(\(x), \(y)) is painted")
    }
  }

  @Test
  func `with no accent the box takes the colour of the selection ring`() throws {
    let box = try Self.paintedBox(zoom: 1, accent: nil)
    var shape = try SceneSample.shape(
      frame: Rect(x: 0, y: 0, width: 100, height: 50),
      fill: SceneSample.clear,
      hasBase: false,
    )
    shape.isSelected = true
    var ring = Bitmap(width: 200, height: 150)
    try ring.drawFlipped { context in
      context.translateBy(x: 50, y: 50)
      ScenePainter(appearance: .light).paint(SceneSample.scene([shape]), in: context)
    }

    let ringPixel = ring.pixel(x: 153, y: 75)
    try #require(ringPixel.alpha == 255)
    #expect(box.pixel(x: 149, y: 75).isClose(to: ringPixel), "\(box.pixel(x: 149, y: 75))")
  }

  @Test
  func `the box is painted over everything, cards and rings included`() throws {
    let scene = try Self.busyScene()
    let box = Rect(x: 10, y: 5, width: 80, height: 40)

    let plain = try Self.painted(scene)
    let boxed = try Self.painted(scene.showing(selectionBox: box))

    // Over the card's middle, over the red box, and on the box's left edge.
    #expect(boxed.pixel(x: 100, y: 75) != plain.pixel(x: 100, y: 75))
    let overRed = boxed.pixel(x: 65, y: 90)
    #expect(overRed.isClose(to: Pixel(red: 224, green: 0, blue: 31, alpha: 255)), "\(overRed)")
    #expect(boxed.pixel(x: 60, y: 75).isClose(to: Pixel(Self.accent)))
    // The ring round the red box, outside the selection box, is untouched.
    #expect(boxed.pixel(x: 153, y: 75) == plain.pixel(x: 153, y: 75))
  }

  @Test
  func `a scene whose box is taken away paints as it did before`() throws {
    let scene = try Self.busyScene()

    let plain = try Self.painted(scene)
    let cleared = try Self.painted(
      scene.showing(selectionBox: Rect(x: 10, y: 5, width: 80, height: 40))
        .showing(selectionBox: nil),
    )

    #expect(cleared.bytes == plain.bytes)
  }
}

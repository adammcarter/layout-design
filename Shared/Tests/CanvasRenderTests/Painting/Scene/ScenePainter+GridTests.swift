import CoreBehaviour
import CoreDiagram
import CoreGeometry
import CoreGraphics
import Foundation
import Testing
@testable import CanvasRender

/// The grid's dots as the painter paints them: at multiples of the step in the scene's own
/// units, thinned at a small zoom, the same size on screen at any zoom, quiet in either
/// appearance, under every item, in a live picture but never in a PNG, and nothing at all
/// without a grid.
struct ScenePainterGridTests {
  /// Pixels per point of the canvas bitmaps.
  private static let pixels = 4.0

  /// A red box from 100 to 140 on both axes: its canvas area runs from 60 to 180.
  private static func scene() throws -> DiagramScene {
    try SceneSample.scene([SceneSample.shape(frame: Rect(x: 100, y: 100, width: 40, height: 40))])
  }

  /// The scene's canvas as `paintCanvas` paints it, at four pixels a point, with the grid.
  private static func canvas(
    grid: CanvasGrid?,
    appearance: CanvasAppearance = .light,
  ) throws -> Bitmap {
    let scene = try scene()
    let area = CanvasArea.rect(around: scene)
    var bitmap = Bitmap(width: Int(area.width * pixels), height: Int(area.height * pixels))
    try bitmap.drawFlipped { context in
      context.scaleBy(x: pixels, y: pixels)
      ScenePainter(appearance: appearance).showingGrid(grid).paintCanvas(scene, in: context)
    }
    return bitmap
  }

  /// The pixel of the scene's canvas whose top-left corner is the scene's point.
  private static func pixel(
    _ bitmap: Bitmap,
    atScene x: Double,
    _ y: Double,
  ) -> Pixel {
    bitmap.pixel(x: Int((x - 60) * pixels), y: Int((y - 60) * pixels))
  }

  /// The grid alone, painted at the zoom over the rectangle of the scene, on a clear bitmap of
  /// the given pixels per unit of the scene.
  private static func dots(
    zoom: Double,
    across rect: CGRect,
    pixelsPerUnit: Double,
    appearance: CanvasAppearance = .light,
  ) throws -> (bitmap: Bitmap, count: Int) {
    var bitmap = Bitmap(
      width: Int((rect.width * pixelsPerUnit).rounded(.up)),
      height: Int((rect.height * pixelsPerUnit).rounded(.up)),
    )
    var count = 0
    try bitmap.drawFlipped { context in
      context.scaleBy(x: pixelsPerUnit, y: pixelsPerUnit)
      context.translateBy(x: -rect.minX, y: -rect.minY)
      count = ScenePainter(appearance: appearance, zoom: zoom).showingGrid(.standard)
        .paintGrid(across: rect, in: context)
    }
    return (bitmap, count)
  }

  @Test
  func `a dot sits at every multiple of the step in the scene's units, none between`() throws {
    let bitmap = try Self.canvas(grid: .standard)
    let canvas = Pixel(ScenePainter(appearance: .light).canvasColor)

    for (x, y) in [(80.0, 80.0), (160, 80), (80, 160), (160, 160), (60, 100)] {
      let pixel = Self.pixel(bitmap, atScene: x, y)
      #expect(canvas.red - pixel.red > 40, "at \(x), \(y): \(pixel)")
    }
    for (x, y) in [(70.0, 70.0), (90, 90), (150, 170), (170, 110)] {
      #expect(Self.pixel(bitmap, atScene: x, y).isClose(to: canvas), "at \(x), \(y)")
    }
  }

  @Test
  func `every item is painted over the dots`() throws {
    let bitmap = try Self.canvas(grid: .standard)

    #expect(Self.pixel(bitmap, atScene: 120, 120) == Pixel(red: 255, green: 0, blue: 0, alpha: 255))
  }

  @Test
  func `with no grid the canvas is exactly what it was, with no dots`() throws {
    let scene = try Self.scene()
    let area = CanvasArea.rect(around: scene)
    var plain = Bitmap(width: Int(area.width * Self.pixels), height: Int(area.height * Self.pixels))
    try plain.drawFlipped { context in
      context.scaleBy(x: Self.pixels, y: Self.pixels)
      ScenePainter(appearance: .light).paintCanvas(scene, in: context)
    }

    let none = try Self.canvas(grid: nil)

    #expect(none.bytes.count == plain.bytes.count)
    #expect(zip(none.bytes, plain.bytes).count { one, other in one != other } == 0)
    let canvas = Pixel(ScenePainter(appearance: .light).canvasColor)
    #expect(Self.pixel(none, atScene: 80, 80).isClose(to: canvas))
  }

  @Test(
    arguments: [
      (0.1, 8),
      (0.25, 2),
      (0.5, 1),
      (1.0, 1),
      (4.0, 1),
    ],
  )
  func `at each zoom only the dots standing 10 points apart on screen are painted`(
    zoom: Double,
    steps: Int,
  ) throws {
    let spacing = 20.0 * Double(steps)
    let perUnit = zoom * 4

    let (bitmap, _) = try Self.dots(
      zoom: zoom,
      across: CGRect(x: 0, y: 0, width: spacing * 2, height: spacing * 2),
      pixelsPerUnit: perUnit,
    )

    let shown = Int(spacing * perUnit)
    try #require(shown < bitmap.width && shown < bitmap.height)
    #expect(bitmap.pixel(x: shown, y: shown).alpha > 0)
    let between = Int((steps > 1 ? spacing / 2 : 10) * perUnit)
    #expect(bitmap.pixel(x: between, y: between).alpha == 0)
    #expect(bitmap.pixel(x: between, y: shown).alpha == 0)
  }

  @Test(arguments: [0.1, 0.25, 0.5, 1, 4])
  func `a dot is 1.5 to 2 points across on screen at every zoom`(zoom: Double) throws {
    let spacing = CanvasGrid.standard.spacing(atZoom: zoom)
    let perUnit = zoom * 4
    let (bitmap, _) = try Self.dots(
      zoom: zoom,
      across: CGRect(x: 0, y: 0, width: spacing * 2, height: spacing * 2),
      pixelsPerUnit: perUnit,
    )

    // The dot at (spacing, spacing): its coverage, summed, is its area in pixels.
    let centre = Int(spacing * perUnit)
    try #require(centre - 12 >= 0 && centre + 12 < bitmap.width && centre + 12 < bitmap.height)
    var covered = 0.0
    for y in centre - 12 ... centre + 12 {
      for x in centre - 12 ... centre + 12 {
        covered += Double(bitmap.pixel(x: x, y: y).alpha) / 255
      }
    }
    let strength = Double(Pixel(CanvasPalette(appearance: .light).gridDot).alpha) / 255
    let across = 2 * (covered / strength / Double.pi).squareRoot() / 4

    #expect(across >= 1.5 && across <= 2, "\(across) points across")
  }

  @Test
  func `a dot two drawn rectangles both touch is painted once, never darker`() throws {
    var once = Bitmap(width: 160, height: 160)
    var twice = Bitmap(width: 160, height: 160)
    let painter = ScenePainter(appearance: .light).showingGrid(.standard)
    try once.drawFlipped { context in
      context.scaleBy(x: 4, y: 4)
      painter.paintGrid(across: CGRect(x: 0, y: 0, width: 40, height: 40), in: context)
    }
    try twice.drawFlipped { context in
      context.scaleBy(x: 4, y: 4)
      painter.drawing(only: [
        CGRect(x: 0, y: 0, width: 20, height: 40),
        CGRect(x: 20, y: 0, width: 20, height: 40),
      ])
      .paintGrid(across: CGRect(x: 0, y: 0, width: 40, height: 40), in: context)
    }

    #expect(twice.pixel(x: 80, y: 80) == once.pixel(x: 80, y: 80))
    #expect(once.pixel(x: 80, y: 80).alpha > 0)
  }

  @Test
  func `a full 1,800 by 1,200 window at 10% paints 8,588 dots, never a grey wash`() throws {
    let (_, count) = try Self.dots(
      zoom: 0.1,
      across: CGRect(x: -7, y: -3, width: 18000, height: 12000),
      pixelsPerUnit: 0.1,
    )

    // 113 columns of dots 160 units apart from 0 to 17,920, by 76 rows from 0 to 12,000.
    #expect(count == 113 * 76)
    #expect(count <= (1800 / 10 + 1) * (1200 / 10 + 1))
  }

  @Test(arguments: [CanvasAppearance.light, .dark])
  func `a dot is the canvas's ink at a low strength in either appearance`(
    appearance: CanvasAppearance,
  ) throws {
    let (bitmap, _) = try Self.dots(
      zoom: 1,
      across: CGRect(x: 0, y: 0, width: 40, height: 40),
      pixelsPerUnit: 4,
      appearance: appearance,
    )

    let dot = bitmap.pixel(x: 80, y: 80)
    #expect(dot.alpha >= 38 && dot.alpha <= 90, "\(dot)")
    let ink = appearance == .light ? 0 : dot.alpha
    #expect(dot.red == ink && dot.green == ink && dot.blue == ink, "\(dot)")
  }

  @Test
  func `a picture painted with no grid is exactly the canvas painted with none`() throws {
    let scene = try Self.scene()
    let area = CanvasArea.rect(around: scene)
    let image = try #require(ScenePicture.image(
      of: scene,
      in: area,
      scale: Self.pixels,
      painter: ScenePainter(appearance: .light),
    ))
    var picture = Bitmap(width: image.width, height: image.height)
    try picture.draw { context in
      context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
    }

    let canvas = try Self.canvas(grid: nil)

    #expect(picture.bytes.count == canvas.bytes.count)
    #expect(zip(picture.bytes, canvas.bytes).count { one, other in one != other } == 0)
    let color = Pixel(ScenePainter(appearance: .light).canvasColor)
    #expect(Self.pixel(picture, atScene: 80, 80).isClose(to: color))
  }

  @Test
  func `a live picture with the grid shows its dots, a PNG never does`() throws {
    let scene = try Self.scene()
    let area = CanvasArea.rect(around: scene)
    let canvas = Pixel(ScenePainter(appearance: .light).canvasColor)
    let image = try #require(ScenePicture.image(
      of: scene,
      in: area,
      scale: Self.pixels,
      painter: ScenePainter(appearance: .light).showingGrid(.standard),
    ))
    var live = Bitmap(width: image.width, height: image.height)
    try live.draw { context in
      context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
    }

    let png = try Bitmap(png: #require(ScenePicture.png(
      of: scene,
      appearance: .light,
      scale: Self.pixels,
    )))

    #expect(canvas.red - Self.pixel(live, atScene: 80, 80).red > 40)
    #expect(Self.pixel(png, atScene: 80, 80).isClose(to: canvas))
    #expect(Self.pixel(png, atScene: 160, 160).isClose(to: canvas))
  }
}

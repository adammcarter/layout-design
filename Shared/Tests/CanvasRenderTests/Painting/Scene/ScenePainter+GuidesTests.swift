import CanvasRender
import CoreBehaviour
import CoreGeometry
import CoreGraphics
import Testing

struct ScenePainterGuidesTests {
  private static let accent = CGColor(srgbRed: 0, green: 0, blue: 1, alpha: 1)

  /// The system's yellow in each appearance.
  private static func yellow(_ appearance: CanvasAppearance) -> Pixel {
    switch appearance {
    case .light:
      Pixel(CGColor(srgbRed: 1, green: 0.8, blue: 0, alpha: 1))
    case .dark:
      Pixel(CGColor(srgbRed: 1, green: 0.839, blue: 0, alpha: 1))
    }
  }

  /// A guide down at x 100.5 on screen from y 50 to 150, and one across at y 75.5 from x 50
  /// to 200, over an empty scene at the zoom, in a 200 by 150 bitmap.
  private static func paintedGuides(
    zoom: Double,
    appearance: CanvasAppearance,
  ) throws -> Bitmap {
    let scene = DiagramScene(shapes: [], connectors: [], notes: [], bounds: nil).showing(guides: [
      SceneGuide(start: Point(x: 50.5 / zoom, y: 0), end: Point(x: 50.5 / zoom, y: 100 / zoom)),
      SceneGuide(start: Point(x: 0, y: 25.5 / zoom), end: Point(x: 150 / zoom, y: 25.5 / zoom)),
    ])
    var bitmap = Bitmap(width: 200, height: 150)
    try bitmap.drawFlipped { context in
      context.translateBy(x: 50, y: 50)
      context.scaleBy(x: zoom, y: zoom)
      ScenePainter(appearance: appearance, accent: Self.accent, zoom: zoom)
        .paint(scene, in: context)
    }
    return bitmap
  }

  /// A selected red box from (0, 0) to (100, 50) under a note's card from (20, 10) to
  /// (80, 40).
  private static func busyScene() throws -> DiagramScene {
    var shape = try SceneSample.shape(frame: Rect(x: 0, y: 0, width: 100, height: 50))
    shape.isSelected = true
    return try SceneSample.scene(
      [shape],
      notes: [SceneSample.note(frame: Rect(x: 20, y: 10, width: 60, height: 30))],
    )
  }

  /// A guide down at x 50.5 from y -20 to 70: on screen, column 100 from row 30 to 120.
  private static let guide = SceneGuide(
    start: Point(x: 50.5, y: -20),
    end: Point(x: 50.5, y: 70),
  )

  private static func painted(_ scene: DiagramScene) throws -> Bitmap {
    var bitmap = Bitmap(width: 200, height: 150)
    try bitmap.drawFlipped { context in
      context.translateBy(x: 50, y: 50)
      ScenePainter(appearance: .light, accent: Self.accent).paint(scene, in: context)
    }
    return bitmap
  }

  @Test(arguments: [0.1, 4], [CanvasAppearance.light, .dark])
  func `a guide is a 1 point line in the system's yellow on screen at any zoom`(
    zoom: Double,
    appearance: CanvasAppearance,
  ) throws {
    let bitmap = try Self.paintedGuides(zoom: zoom, appearance: appearance)
    let yellow = Self.yellow(appearance)

    for (x, y) in [(100, 60), (100, 140), (60, 75), (190, 75)] {
      let pixel = bitmap.pixel(x: x, y: y)
      #expect(pixel.isClose(to: yellow), "(\(x), \(y)) is \(pixel)")
    }
    for (x, y) in [(99, 120), (101, 120), (150, 74), (150, 76), (100, 40), (40, 75)] {
      #expect(bitmap.pixel(x: x, y: y).alpha == 0, "(\(x), \(y)) is painted")
    }
  }

  @Test
  func `a guide is painted over cards and rings, and under the selection box`() throws {
    let scene = try Self.busyScene()
    let yellow = Self.yellow(.light)

    let guided = try Self.painted(scene.showing(guides: [Self.guide]))
    let boxed = try Self.painted(
      scene.showing(guides: [Self.guide])
        .showing(selectionBox: Rect(x: 10, y: 5, width: 80, height: 40)),
    )

    // Over the card's middle, and over the ring above the red box.
    for (x, y) in [(100, 75), (100, 46)] {
      let pixel = guided.pixel(x: x, y: y)
      #expect(pixel.isClose(to: yellow), "(\(x), \(y)) is \(pixel)")
    }
    let tinted = boxed.pixel(x: 100, y: 75)
    #expect(!tinted.isClose(to: yellow), "\(tinted)")
  }

  @Test
  func `a scene whose guides are taken away paints as it did before`() throws {
    let scene = try Self.busyScene()

    let plain = try Self.painted(scene)
    let cleared = try Self.painted(scene.showing(guides: [Self.guide]).showing(guides: []))

    #expect(cleared.bytes == plain.bytes)
  }
}

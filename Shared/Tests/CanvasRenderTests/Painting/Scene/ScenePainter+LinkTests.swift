import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import CoreGraphics
import Testing

struct ScenePainterLinkTests {
  private static let accent = CGColor(srgbRed: 0, green: 0, blue: 1, alpha: 1)

  /// An arrow being drawn across from (60, 75.5) to (150, 75.5) on screen, over an empty
  /// scene at the zoom, in a 200 by 150 bitmap.
  private static func paintedLink(zoom: Double) throws -> Bitmap {
    let scene = DiagramScene(shapes: [], connectors: [], notes: [], bounds: nil)
      .showing(link: SceneLink(
        start: Point(x: 10 / zoom, y: 25.5 / zoom),
        end: Point(x: 100 / zoom, y: 25.5 / zoom),
        target: nil,
      ))
    var bitmap = Bitmap(width: 200, height: 150)
    try bitmap.drawFlipped { context in
      context.translateBy(x: 50, y: 50)
      context.scaleBy(x: zoom, y: zoom)
      ScenePainter(appearance: .light, accent: Self.accent, zoom: zoom).paint(scene, in: context)
    }
    return bitmap
  }

  /// A red box from (0, 0) to (100, 50), selected or not.
  private static func box(isSelected: Bool) throws -> DiagramScene {
    var shape = try SceneSample.shape(frame: Rect(x: 0, y: 0, width: 100, height: 50))
    shape.isSelected = isSelected
    return SceneSample.scene([shape])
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
  func `the line is 1.5 points thick in the accent colour, with a filled head at the pointer`(
    zoom: Double,
  ) throws {
    let bitmap = try Self.paintedLink(zoom: zoom)
    let accent = Pixel(Self.accent)

    for (x, y) in [(70, 75), (120, 75), (143, 73), (143, 77)] {
      let pixel = bitmap.pixel(x: x, y: y)
      #expect(pixel.isClose(to: accent), "(\(x), \(y)) is \(pixel)")
    }
    for (x, y) in [(70, 73), (70, 77), (120, 73), (143, 70), (143, 80), (152, 75), (58, 75)] {
      #expect(bitmap.pixel(x: x, y: y).alpha == 0, "(\(x), \(y)) is painted")
    }
    // The rows either side of the line are a quarter covered: 1.5 points from 74.75 to 76.25.
    for (x, y) in [(70, 74), (70, 76), (120, 74), (120, 76)] {
      let alpha = bitmap.pixel(x: x, y: y).alpha
      #expect((40 ... 90).contains(alpha), "(\(x), \(y)) has alpha \(alpha)")
    }
  }

  @Test
  func `the target gets the ring a selected shape gets`() throws {
    let selected = try Self.painted(Self.box(isSelected: true))
    let target = try Self.box(isSelected: false).showing(link: SceneLink(
      start: Point(x: -500, y: -500),
      end: Point(x: -400, y: -500),
      target: ItemIdentifier(validating: "a"),
    ))

    let painted = try Self.painted(target)

    #expect(painted.bytes == selected.bytes)
    #expect(try painted.bytes != Self.painted(Self.box(isSelected: false)).bytes)
  }

  @Test
  func `a scene whose arrow being drawn is taken away paints as before`() throws {
    let scene = try Self.box(isSelected: true)
    let plain = try Self.painted(scene)
    let link = try SceneLink(
      start: Point(x: 20, y: 70),
      end: Point(x: 90, y: 80),
      target: ItemIdentifier(validating: "a"),
    )

    let cleared = try Self.painted(scene.showing(link: link).showing(link: nil))

    #expect(cleared.bytes == plain.bytes)
  }
}

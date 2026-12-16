import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import CoreGraphics
import Testing

struct ScenePainterLinkDotTests {
  private static let accent = CGColor(srgbRed: 0, green: 0, blue: 1, alpha: 1)

  /// A dot on the side whose centre, 18 points out from its anchor, lands on the middle of
  /// pixel (100, 75) on screen, over an empty scene at the zoom, in a 200 by 150 bitmap.
  private static func paintedDot(
    zoom: Double,
    side: HandleEdge,
  ) throws -> Bitmap {
    var scene = DiagramScene(shapes: [], connectors: [], notes: [], bounds: nil)
    let anchor = side == .right ? Point(x: 32.5, y: 25.5) : Point(x: 50.5, y: 7.5)
    scene.linkDot = try SceneLinkDot(
      shape: ItemIdentifier(validating: "a"),
      anchor: Point(x: anchor.x / zoom, y: anchor.y / zoom),
      side: side,
    )
    var bitmap = Bitmap(width: 200, height: 150)
    try bitmap.drawFlipped { context in
      context.translateBy(x: 50, y: 50)
      context.scaleBy(x: zoom, y: zoom)
      ScenePainter(appearance: .light, accent: Self.accent, zoom: zoom).paint(scene, in: context)
    }
    return bitmap
  }

  /// A selected red box from (0, 0) to (100, 50), painted 50 points in.
  private static func selectedBox() throws -> DiagramScene {
    var shape = try SceneSample.shape(frame: Rect(x: 0, y: 0, width: 100, height: 50))
    shape.isSelected = true
    return SceneSample.scene([shape])
  }

  /// A dot whose centre lands on the middle of pixel (154, 75), over the selected box's ring.
  private static func dotOnRing() throws -> SceneLinkDot {
    try SceneLinkDot(
      shape: ItemIdentifier(validating: "a"),
      anchor: Point(x: 86.5, y: 25.5),
      side: .right,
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

  @Test(arguments: [0.1, 1, 4], [HandleEdge.right, .bottom])
  func `the dot is 10 points across, 18 out, accent with a canvas outline, at any zoom`(
    zoom: Double,
    side: HandleEdge,
  ) throws {
    let bitmap = try Self.paintedDot(zoom: zoom, side: side)
    let accent = Pixel(Self.accent)
    let canvas = Pixel(ScenePainter(appearance: .light).canvasColor)

    for (x, y) in [(100, 75), (102, 75), (98, 75), (100, 73), (100, 77)] {
      let pixel = bitmap.pixel(x: x, y: y)
      #expect(pixel.isClose(to: accent), "(\(x), \(y)) is \(pixel)")
    }
    for (x, y) in [(104, 75), (96, 75), (100, 71), (100, 79)] {
      let pixel = bitmap.pixel(x: x, y: y)
      #expect(pixel.isClose(to: canvas), "(\(x), \(y)) is \(pixel)")
    }
    for (x, y) in [(106, 75), (94, 75), (100, 69), (100, 81)] {
      #expect(bitmap.pixel(x: x, y: y).alpha == 0, "(\(x), \(y)) is painted")
    }
  }

  @Test
  func `the dot is painted over the ring of the selected box`() throws {
    var scene = try Self.selectedBox()
    let plain = try Self.painted(scene)
    scene.linkDot = try Self.dotOnRing()

    let dotted = try Self.painted(scene)

    #expect(plain.pixel(x: 154, y: 79).isClose(to: Pixel(Self.accent)))
    let canvas = Pixel(ScenePainter(appearance: .light).canvasColor)
    #expect(dotted.pixel(x: 154, y: 79).isClose(to: canvas), "\(dotted.pixel(x: 154, y: 79))")
  }

  @Test
  func `the dot is painted over a handle`() throws {
    var scene = try Self.selectedBox()
    scene.handles = [SceneHandle(edge: .right, point: Point(x: 104.5, y: 25.5))]
    let plain = try Self.painted(scene)
    scene.linkDot = try Self.dotOnRing()

    let dotted = try Self.painted(scene)

    let canvas = Pixel(ScenePainter(appearance: .light).canvasColor)
    #expect(plain.pixel(x: 154, y: 75).isClose(to: canvas))
    #expect(dotted.pixel(x: 154, y: 75).isClose(to: Pixel(Self.accent)))
  }

  @Test
  func `a scene with no dot paints as before`() throws {
    var scene = try Self.selectedBox()
    let plain = try Self.painted(scene)
    scene.linkDot = try Self.dotOnRing()
    scene.linkDot = nil

    let cleared = try Self.painted(scene)

    #expect(cleared.bytes == plain.bytes)
  }
}

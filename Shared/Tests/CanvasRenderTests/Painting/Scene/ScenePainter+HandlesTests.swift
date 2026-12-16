import CanvasRender
import CoreBehaviour
import CoreGeometry
import CoreGraphics
import Testing

struct ScenePainterHandlesTests {
  private static let accent = CGColor(srgbRed: 0, green: 0, blue: 1, alpha: 1)

  /// A handle whose point lands at (100, 75) on screen, over an empty scene at the zoom, in a
  /// 200 by 150 bitmap.
  private static func paintedHandle(zoom: Double) throws -> Bitmap {
    var scene = DiagramScene(shapes: [], connectors: [], notes: [], bounds: nil)
    scene.handles = [SceneHandle(edge: .right, point: Point(x: 50 / zoom, y: 25 / zoom))]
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

  private static func painted(_ scene: DiagramScene) throws -> Bitmap {
    var bitmap = Bitmap(width: 200, height: 150)
    try bitmap.drawFlipped { context in
      context.translateBy(x: 50, y: 50)
      ScenePainter(appearance: .light, accent: Self.accent).paint(scene, in: context)
    }
    return bitmap
  }

  @Test(arguments: [0.1, 1, 4])
  func `a handle is 8 points square, canvas filled, with a 1 point accent outline, at any zoom`(
    zoom: Double,
  ) throws {
    let bitmap = try Self.paintedHandle(zoom: zoom)
    let outline = Pixel(Self.accent)
    let canvas = Pixel(ScenePainter(appearance: .light).canvasColor)

    for (x, y) in [(96, 75), (103, 75), (100, 71), (100, 78), (96, 71), (103, 78)] {
      let pixel = bitmap.pixel(x: x, y: y)
      #expect(pixel.isClose(to: outline), "(\(x), \(y)) is \(pixel)")
    }
    for (x, y) in [(97, 75), (102, 75), (100, 72), (100, 77), (100, 75)] {
      let pixel = bitmap.pixel(x: x, y: y)
      #expect(pixel.isClose(to: canvas), "(\(x), \(y)) is \(pixel)")
    }
    for (x, y) in [(95, 75), (104, 75), (100, 70), (100, 79)] {
      #expect(bitmap.pixel(x: x, y: y).alpha == 0, "(\(x), \(y)) is painted")
    }
  }

  @Test
  func `a handle is painted over the box and its ring`() throws {
    var scene = try Self.selectedBox()
    let plain = try Self.painted(scene)
    scene.handles = [SceneHandle(edge: .right, point: Point(x: 102, y: 25))]

    let handled = try Self.painted(scene)

    let canvas = Pixel(ScenePainter(appearance: .light).canvasColor)
    #expect(plain.pixel(x: 153, y: 75).isClose(to: Pixel(Self.accent)))
    #expect(handled.pixel(x: 153, y: 75).isClose(to: canvas), "\(handled.pixel(x: 153, y: 75))")
    #expect(handled.pixel(x: 149, y: 75).isClose(to: canvas), "\(handled.pixel(x: 149, y: 75))")
  }

  @Test
  func `a scene with no handles paints as before, with no square at a selected box's corner`(
  ) throws {
    var scene = try Self.selectedBox()
    let plain = try Self.painted(scene)
    scene.handles = [SceneHandle(edge: .right, point: Point(x: 100, y: 25))]
    scene.handles = []

    let cleared = try Self.painted(scene)

    #expect(cleared.bytes == plain.bytes)
    let red = Pixel(red: 255, green: 0, blue: 0, alpha: 255)
    for (x, y) in [(51, 51), (148, 98), (148, 75)] {
      #expect(
        cleared.pixel(x: x, y: y).isClose(to: red),
        "(\(x), \(y)) is \(cleared.pixel(x: x, y: y))",
      )
    }
  }
}

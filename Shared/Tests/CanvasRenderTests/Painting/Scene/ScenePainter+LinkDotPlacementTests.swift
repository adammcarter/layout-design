import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import CoreGraphics
import Testing

struct ScenePainterLinkDotPlacementTests {
  private static let accent = CGColor(srgbRed: 0, green: 0, blue: 1, alpha: 1)

  /// Where the scene's origin lands on screen: the box's right side middle, (100, 25), lands
  /// at (60, 75).
  private static func offset(zoom: Double) -> CGPoint {
    CGPoint(x: 60 - 100 * zoom, y: 75 - 25 * zoom)
  }

  /// The middle, on screen, of the pixels painted wholly in the accent colour right of the
  /// box's ring: the dot's centre as the painter drew it.
  private static func paintedCentre(in bitmap: Bitmap) -> CGPoint? {
    let accent = Pixel(Self.accent)
    var points: [CGPoint] = []
    for y in 55 ..< 95 {
      for x in 68 ..< 110 where bitmap.pixel(x: x, y: y).isClose(to: accent, allowance: 0) {
        points.append(CGPoint(x: Double(x) + 0.5, y: Double(y) + 0.5))
      }
    }
    guard !points.isEmpty else {
      return nil
    }

    let count = Double(points.count)
    return CGPoint(
      x: points.map(\.x).reduce(0, +) / count,
      y: points.map(\.y).reduce(0, +) / count,
    )
  }

  @Test(arguments: [0.1, 1, 4])
  func `the dot is painted where the session finds it, at any zoom`(zoom: Double) throws {
    var scene = try SceneSample.scene([SceneSample.shape(frame: Rect(
      x: 0,
      y: 0,
      width: 100,
      height: 50,
    ))])
    scene.direction = .right
    let diagram = Diagram(title: "Plain", direction: .right)
    let slop = 3 / zoom
    var session = CanvasSession()
    session.handle(
      .pressed(point: Point(x: 50, y: 25), slop: slop, extending: false),
      on: scene,
      of: diagram,
    )
    session.handle(.released(point: Point(x: 50, y: 25)), on: scene, of: diagram)
    let offset = Self.offset(zoom: zoom)
    var bitmap = Bitmap(width: 200, height: 150)
    try bitmap.drawFlipped { context in
      context.translateBy(x: offset.x, y: offset.y)
      context.scaleBy(x: zoom, y: zoom)
      ScenePainter(appearance: .light, accent: Self.accent, zoom: zoom)
        .paint(scene.selecting(session.selection), in: context)
    }
    let painted = try #require(Self.paintedCentre(in: bitmap))
    let press = Point(x: (painted.x - offset.x) / zoom, y: (painted.y - offset.y) / zoom)

    session.handle(.pressed(point: press, slop: slop, extending: false), on: scene, of: diagram)
    session.handle(.moved(to: Point(x: 900, y: 900)), on: scene, of: diagram)

    let start = try #require(session.link?.start)
    let onScreen = CGPoint(x: offset.x + start.x * zoom, y: offset.y + start.y * zoom)
    #expect(abs(onScreen.x - painted.x) < 0.25, "painted at \(painted), found at \(onScreen)")
    #expect(abs(onScreen.y - painted.y) < 0.25, "painted at \(painted), found at \(onScreen)")
    #expect(abs(painted.x - 78) < 0.25, "painted at \(painted)")
  }
}

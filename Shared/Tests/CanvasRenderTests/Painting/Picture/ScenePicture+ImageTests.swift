import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import CoreGraphics
import Testing

/// A picture of part of the canvas: the canvas colour over all of the part, then the scene as
/// the painter paints it, marks included, at the scale, so it is what painting the canvas live
/// shows there, each pixel to within a level of rounding, wherever the part lies, in or past the
/// scene's own area.
struct ScenePictureImageTests {
  private typealias Sample = MotionSample

  private static func scene() throws -> DiagramScene {
    var scene = try Sample.scene(Sample.diagram())
    scene.shapes[0].isSelected = true
    return scene
  }

  /// The canvas painted live into a bitmap of the area round the scene at the scale.
  private static func live(
    _ scene: DiagramScene,
    scale: Double,
  ) throws -> Bitmap {
    let area = CanvasArea.rect(around: scene)
    var bitmap = Bitmap(
      width: ScenePicture.pixelCount(ofPoints: area.width, scale: scale),
      height: ScenePicture.pixelCount(ofPoints: area.height, scale: scale),
    )
    try bitmap.drawFlipped { context in
      context.scaleBy(x: scale, y: scale)
      ScenePainter(appearance: .light).paintCanvas(scene, in: context)
    }
    return bitmap
  }

  private static func pixels(of image: CGImage) throws -> Bitmap {
    var bitmap = Bitmap(width: image.width, height: image.height)
    try bitmap.draw { context in
      context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
    }
    return bitmap
  }

  @Test(arguments: [1.0, 2, 3])
  func `a part of the canvas is what painting the canvas live shows there, to a level`(
    scale: Double,
  ) throws {
    let scene = try Self.scene()
    let area = CanvasArea.rect(around: scene)
    let part = CGRect(x: area.minX + 50, y: area.minY + 30, width: 300, height: 200)
    let live = try Self.live(scene, scale: scale)

    let image = try #require(ScenePicture.image(
      of: scene,
      in: part,
      scale: scale,
      painter: ScenePainter(appearance: .light),
    ))
    let picture = try Self.pixels(of: image)

    #expect(picture.width == Int(300 * scale))
    #expect(picture.height == Int(200 * scale))
    var differing: [String] = []
    for y in 0 ..< picture.height {
      for x in 0 ..< picture.width {
        let one = picture.pixel(x: x, y: y)
        let other = live.pixel(x: x + Int(50 * scale), y: y + Int(30 * scale))
        if !one.isClose(to: other, allowance: 1) {
          differing.append("\(x),\(y) \(one) \(other)")
        }
      }
    }
    #expect(differing.isEmpty, "\(differing.prefix(6))")
  }

  @Test
  func `a part past the scene's own area is the canvas colour there`() throws {
    let scene = try Self.scene()
    let area = CanvasArea.rect(around: scene)
    let painter = ScenePainter(appearance: .dark)
    let part = CGRect(x: area.maxX + 100, y: area.maxY + 100, width: 40, height: 30)

    let image = try #require(ScenePicture.image(of: scene, in: part, scale: 2, painter: painter))
    let picture = try Self.pixels(of: image)

    let canvas = Pixel(painter.canvasColor)
    for (x, y) in [(0, 0), (40, 30), (79, 59)] {
      #expect(picture.pixel(x: x, y: y).isClose(to: canvas, allowance: 1), "\(x), \(y)")
    }
  }

  /// Scales and parts of the canvas of which no picture can be made.
  static let unmakeable: [(Double, CGRect)] = [
    (0, CGRect(x: 0, y: 0, width: 10, height: 10)),
    (-1, CGRect(x: 0, y: 0, width: 10, height: 10)),
    (Double.nan, CGRect(x: 0, y: 0, width: 10, height: 10)),
    (2, CGRect.zero),
    (2, CGRect.null),
    (2, CGRect.infinite),
  ]

  @Test(arguments: unmakeable)
  func `no picture is made at a scale that is not positive or of no area`(
    scale: Double,
    part: CGRect,
  ) throws {
    let image = try ScenePicture.image(
      of: Self.scene(),
      in: part,
      scale: scale,
      painter: ScenePainter(appearance: .light),
    )

    #expect(image == nil)
  }
}

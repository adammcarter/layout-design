import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Foundation
import Testing

/// A picture of part of a scene: the rectangle round the named items, with the margin.
struct ScenePictureFocusTests {
  private static let left = Rect(x: 0, y: 0, width: 100, height: 50)
  private static let right = Rect(x: 300, y: 200, width: 100, height: 50)
  private static let canvas = Pixel(ScenePainter(appearance: .light).canvasColor)
  private static let red = Pixel(red: 255, green: 0, blue: 0, alpha: 255)
  private static let blue = Pixel(red: 0, green: 0, blue: 255, alpha: 255)

  /// A red box on the left and a blue box down to the right, joined by a red line.
  private static func scene() throws -> DiagramScene {
    try SceneSample.scene(
      [
        SceneSample.shape("left", frame: left),
        SceneSample.shape("right", frame: right, fill: SceneSample.blue),
      ],
      connectors: [
        SceneSample.connector(
          points: [Point(x: 100, y: 25), Point(x: 350, y: 25), Point(x: 350, y: 200)],
          line: SceneSample.line(width: 4),
        ),
      ],
    )
  }

  private static func picture(
    around ids: [String],
    of scene: DiagramScene? = nil,
    scale: Double = 1,
  ) throws -> Bitmap {
    let items = try Set(ids.map(ItemIdentifier.init(validating:)))
    let png = try #require(
      ScenePicture.png(of: scene ?? Self.scene(), around: items, appearance: .light, scale: scale),
    )
    return try Bitmap(png: png)
  }

  @Test(arguments: [1.0, 2.0])
  func `the picture is the named items' bounds plus the margin, times the scale`(
    scale: Double,
  ) throws {
    let one = try Self.picture(around: ["right"], scale: scale)
    let both = try Self.picture(around: ["left", "right"], scale: scale)

    #expect(one.width == Int(180 * scale))
    #expect(one.height == Int(130 * scale))
    #expect(both.width == Int(480 * scale))
    #expect(both.height == Int(330 * scale))
  }

  @Test
  func `the size in points of a part is known before it is drawn`() throws {
    let scene = try Self.scene()
    let one = try #require(ScenePicture.pointSize(
      of: scene,
      around: [ItemIdentifier(validating: "right")],
    ))
    let both = try #require(ScenePicture.pointSize(
      of: scene,
      around: [ItemIdentifier(validating: "left"), ItemIdentifier(validating: "right")],
    ))
    let half = try Self.picture(around: ["left", "right"], scale: 0.5)

    #expect(one.width == 180)
    #expect(one.height == 130)
    #expect(both.width == 480)
    #expect(both.height == 330)
    #expect(half.width == 240)
    #expect(half.height == 165)
    #expect(try ScenePicture.pointSize(
      of: scene,
      around: [ItemIdentifier(validating: "nowhere")],
    ) == nil)
  }

  @Test
  func `the named box is drawn where the margin puts it, and the rest is cropped away`() throws {
    let bitmap = try Self.picture(around: ["right"])

    #expect(bitmap.pixel(x: 90, y: 65).isClose(to: Self.blue), "\(bitmap.pixel(x: 90, y: 65))")
    #expect(bitmap.pixel(x: 5, y: 120).isClose(to: Self.canvas))
    let reds = (0 ..< bitmap.height).flatMap { y in
      (0 ..< bitmap.width).filter { x in
        bitmap.pixel(x: x, y: y).isClose(to: Self.red)
      }
    }
    #expect(reds.count < 4 * 40 + 20, "only the line's last stretch, not the left box")
  }

  @Test
  func `an arrow inside the rectangle is drawn too`() throws {
    let bitmap = try Self.picture(around: ["right"])

    let onLine = bitmap.pixel(x: 90, y: 20)
    #expect(onLine.isClose(to: Self.red), "\(onLine)")
  }

  @Test
  func `a picture of every item is the whole picture, with no selection ring or handles`(
  ) throws {
    let scene = try Self.scene()
    let whole = try Bitmap(
      png: #require(ScenePicture.png(of: scene, appearance: .light, scale: 1)),
    )

    let focused = try Self.picture(around: ["left", "right", "c"], of: scene)

    #expect(focused.bytes == whole.bytes)
  }

  @Test(arguments: [[], ["nowhere"]] as [[String]])
  func `ids that name nothing in the scene give no picture`(ids: [String]) throws {
    let items = try Set(ids.map(ItemIdentifier.init(validating:)))

    #expect(try ScenePicture.png(
      of: Self.scene(),
      around: items,
      appearance: .light,
      scale: 1,
    ) == nil)
  }

  @Test(arguments: [0.0, -1, .infinity, .nan])
  func `a scale that is not a positive number gives no picture of part either`(
    scale: Double,
  ) throws {
    let items: Set = try [ItemIdentifier(validating: "left")]

    #expect(try ScenePicture.png(
      of: Self.scene(),
      around: items,
      appearance: .light,
      scale: scale,
    ) == nil)
  }

  @Test
  func `a PNG's pixel size is read from it`() throws {
    let png = try #require(ScenePicture.png(of: Self.scene(), appearance: .light, scale: 2))
    let bitmap = try Bitmap(png: png)

    let size = try #require(ScenePicture.pixelSize(ofPNG: png))

    #expect(size.width == bitmap.width)
    #expect(size.height == bitmap.height)
    #expect(size.width == 960)
  }

  @Test
  func `data that is not a picture has no pixel size`() {
    #expect(ScenePicture.pixelSize(ofPNG: Data("not a picture".utf8)) == nil)
  }
}

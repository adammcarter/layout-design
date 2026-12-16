import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import CoreGraphics
import Testing

/// Pictures of a scene draw its figures with the pictures handed in, whole and in focus.
struct ScenePictureFigureTests {
  private static let red = Pixel(red: 255, green: 0, blue: 0, alpha: 255)

  /// A box far to the left, and the figure `f` whose card is 100 square at (400, 10), its picture
  /// 80 square at (410, 20).
  private static func scene() throws -> DiagramScene {
    let figure = try SceneFigure(
      id: ItemIdentifier(validating: "f"),
      frame: Rect(x: 400, y: 10, width: 100, height: 100),
      pictureFrame: Rect(x: 410, y: 20, width: 80, height: 80),
      title: nil,
    )
    let box = try SceneSample.shape("a", frame: Rect(x: 0, y: 0, width: 50, height: 50))
    return DiagramScene(
      shapes: [box],
      connectors: [],
      notes: [],
      figures: [figure],
      bounds: Rect(x: 0, y: 0, width: 500, height: 110),
    )
  }

  private static func pictures() throws -> [ItemIdentifier: FigurePicture] {
    try [ItemIdentifier(validating: "f"): FigurePicture.drawn(FigurePDF.solid(
      width: 80,
      height: 80,
    ))]
  }

  @Test
  func `a whole picture draws a figure with its picture`() throws {
    let png = try #require(
      ScenePicture.png(
        of: Self.scene(),
        appearance: .light,
        scale: 1,
        pictures: Self.pictures(),
      ),
    )

    let bitmap = try Bitmap(png: png)

    #expect(bitmap.pixel(x: 490, y: 100).isClose(to: Self.red, allowance: 10))
  }

  @Test
  func `a whole picture with no pictures draws the figure's card empty`() throws {
    let png = try #require(ScenePicture.png(of: Self.scene(), appearance: .light, scale: 1))

    let bitmap = try Bitmap(png: png)

    #expect(!bitmap.pixel(x: 490, y: 100).isClose(to: Self.red, allowance: 60))
  }

  @Test
  func `a picture in focus on a figure is cut round its card and draws its picture`() throws {
    let focus: Set = try [ItemIdentifier(validating: "f")]

    let png = try #require(
      ScenePicture.png(
        of: Self.scene(),
        around: focus,
        appearance: .light,
        scale: 1,
        pictures: Self.pictures(),
      ),
    )

    let size = try #require(ScenePicture.pixelSize(ofPNG: png))
    #expect(size.width == 180)
    #expect(size.height == 180)
    let bitmap = try Bitmap(png: png)
    #expect(bitmap.pixel(x: 90, y: 90).isClose(to: Self.red, allowance: 10))
  }
}

import CanvasRender
import CoreBehaviour
import CoreDiagram
import Foundation
import Testing
import UniformTypeIdentifiers
@testable import AppUI

/// The picture File ▸ Export as PNG… saves: its name, its scale and pixel size, and the PNG
/// itself.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct PictureExportTests {
  /// A document's name and the name its picture is offered under.
  struct Naming: CustomTestStringConvertible, Sendable {
    let document: String?
    let picture: String

    var testDescription: String {
      guard let document else {
        return "untitled"
      }

      return "\"\(document)\""
    }
  }

  @Test(
    arguments: [
      Naming(document: "Checkout.diagram", picture: "Checkout.png"),
      Naming(document: "Checkout", picture: "Checkout.png"),
      Naming(document: "v1.2 plan", picture: "v1.2 plan.png"),
      Naming(document: "v1.2 plan.diagram", picture: "v1.2 plan.png"),
      Naming(document: nil, picture: "Untitled.png"),
      Naming(document: "", picture: "Untitled.png"),
    ],
  )
  func `the picture is named for its document, as a PNG`(naming: Naming) {
    #expect(PictureExport.fileName(forDocumentNamed: naming.document) == naming.picture)
  }

  /// A picture's size in points and the pixels it is saved at.
  struct Sizing: CustomTestStringConvertible, Sendable {
    let points: [Double]
    let pixels: [Int]

    var testDescription: String {
      "\(points[0]) by \(points[1]) points"
    }
  }

  @Test(
    arguments: [
      Sizing(points: [180, 130], pixels: [360, 260]),
      Sizing(points: [4096, 100], pixels: [8192, 200]),
      Sizing(points: [100, 4096], pixels: [200, 8192]),
    ],
  )
  func `a picture that fits is drawn at 2 pixels to a point`(sizing: Sizing) throws {
    let width = sizing.points[0]
    let height = sizing.points[1]
    let size = try #require(PictureExport.pixelSize(width: width, height: height))

    #expect(PictureExport.scale(width: width, height: height) == 2)
    #expect([size.width, size.height] == sizing.pixels)
  }

  @Test(
    arguments: [
      Sizing(points: [10000, 2000], pixels: [8192, 1639]),
      Sizing(points: [3001, 6000], pixels: [4098, 8192]),
      Sizing(points: [20000, 20000], pixels: [8192, 8192]),
    ],
  )
  func `a huge picture is scaled down so its longer side is 8,192 pixels`(sizing: Sizing) throws {
    let width = sizing.points[0]
    let height = sizing.points[1]
    let size = try #require(PictureExport.pixelSize(width: width, height: height))
    let scale = try #require(PictureExport.scale(width: width, height: height))

    #expect([size.width, size.height] == sizing.pixels)
    #expect(scale < 2)
    let drawnAspect = Double(size.width) / Double(size.height)
    let aspect = width / height
    #expect(abs(drawnAspect - aspect) / aspect < 0.001)
  }

  @Test(arguments: [[0.0, 100], [100, 0], [-5, 100], [Double.infinity, 100], [Double.nan, 100]])
  func `a size with no area has no scale`(points: [Double]) {
    #expect(PictureExport.scale(width: points[0], height: points[1]) == nil)
    #expect(PictureExport.pixelSize(width: points[0], height: points[1]) == nil)
  }

  @Test(arguments: [CanvasAppearance.light, .dark])
  func `the PNG of a diagram is the whole diagram at twice its size in points`(
    appearance: CanvasAppearance,
  ) throws {
    let scene = try ExportSample.scene()
    let points = ScenePicture.pointSize(of: scene)

    let png = try #require(PictureExport.png(of: scene, appearance: appearance))
    let size = try #require(ScenePicture.pixelSize(ofPNG: png))

    #expect(size.width == ScenePicture.pixelCount(ofPoints: points.width, scale: 2))
    #expect(size.height == ScenePicture.pixelCount(ofPoints: points.height, scale: 2))
  }

  @Test
  func `the light and dark pictures differ`() throws {
    let scene = try ExportSample.scene()

    let light = try #require(PictureExport.png(of: scene, appearance: .light))
    let dark = try #require(PictureExport.png(of: scene, appearance: .dark))

    #expect(light != dark)
  }

  @Test(arguments: [CanvasAppearance.light, .dark])
  func `what is selected is not marked in the picture`(appearance: CanvasAppearance) throws {
    let scene = try ExportSample.scene()
    let selected = try scene.selecting([DropStage.identifier("a"), DropStage.identifier("g")])

    let plain = try #require(PictureExport.png(of: scene, appearance: appearance))
    let marked = try #require(PictureExport.png(of: selected, appearance: appearance))

    #expect(marked == plain)
  }

  @Test(arguments: [CanvasAppearance.light, .dark])
  func `the save panel is handed the PNG once, as data`(
    appearance: CanvasAppearance,
  ) async throws {
    let scene = try ExportSample.scene()
    let picture = DiagramPNG(
      fileName: "Checkout.png",
      source: DiagramPNGSource(scene: scene, appearance: appearance, pictures: [:]),
    )

    let data = try await picture.exported(as: .png)

    #expect(data == PictureExport.png(of: scene, appearance: appearance))
    #expect(picture.exportedContentTypes() == [.png])
  }

  @Test
  func `an empty diagram has no picture`() {
    let scene = DiagramScene(
      diagram: Diagram(title: "", direction: .down),
      measurer: CoreTextMeasurer(),
    )

    #expect(PictureExport.png(of: scene, appearance: .light) == nil)
  }
}

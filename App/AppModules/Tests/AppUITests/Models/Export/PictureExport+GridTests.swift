import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import CoreGraphics
import Foundation
import ImageIO
import Testing
@testable import AppUI

/// The exported PNG never shows the canvas's grid, whatever the app's grid setting.
@MainActor
struct PictureExportGridTests {
  @Test
  func `the exported picture has no dots with the grid on`() throws {
    let name = "PictureExportGridTests.\(UUID().uuidString)"
    let defaults = try #require(UserDefaults(suiteName: name))
    defer {
      defaults.removePersistentDomain(forName: name)
    }
    #expect(CanvasPreferences(defaults: defaults).showsGrid)
    let shape = try SceneShape(
      id: ItemIdentifier(validating: "a"),
      form: .rectangle,
      frame: Rect(x: 100, y: 100, width: 40, height: 40),
      cornerRadius: 0,
      fill: DiagramColor(red: 1, green: 0, blue: 0, opacity: 1),
      outline: DiagramStroke(
        color: DiagramColor(red: 0, green: 0, blue: 0, opacity: 0),
        width: 0,
        pattern: .solid,
      ),
      hasBase: true,
      icon: nil,
      texts: [],
      badge: nil,
    )
    let scene = DiagramScene(shapes: [shape], connectors: [], notes: [], bounds: shape.frame)

    let png = try #require(PictureExport.png(of: scene, appearance: .light))

    // The area runs from 60 to 180 at two pixels a point: the places of the dots at 60, 80, 160
    // and 180 of the scene, 0, 40, 200 and 239 pixels in, are the canvas colour.
    let source = try #require(CGImageSourceCreateWithData(png as CFData, nil))
    let image = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
    let space = try #require(CGColorSpace(name: CGColorSpace.sRGB))
    let context = try #require(CGContext(
      data: nil,
      width: image.width,
      height: image.height,
      bitsPerComponent: 8,
      bytesPerRow: image.width * 4,
      space: space,
      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue,
    ))
    context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
    let bytes = try #require(context.data).assumingMemoryBound(to: UInt8.self)
    let canvas = Int((ScenePainter(appearance: .light).canvasColor.components?.first ?? 0) * 255)
    for (x, y) in [(40, 40), (200, 40), (40, 200), (200, 200), (0, 0), (239, 239), (0, 120)] {
      let red = Int(bytes[(y * image.width + x) * 4])
      #expect(abs(red - canvas) <= 2, "at \(x), \(y): \(red)")
    }
  }
}

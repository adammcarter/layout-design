import CanvasRender
import CoreDiagram
import CoreGraphics
import Foundation
import ImageIO
import Testing
@testable import AgentMCP

/// The agent's picture never shows the canvas's grid.
struct ScenePictureDrawerGridTests {
  @Test
  func `a blank diagram's picture is the canvas colour all over, with no dots`() throws {
    let drawn = try #require(ScenePictureDrawer().picture(
      of: Diagram(title: "Blank", direction: .down),
      focus: nil,
      scale: 2,
      pictures: [:],
    ))
    let source = try #require(CGImageSourceCreateWithData(drawn.png as CFData, nil))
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

    // 80 points square at two pixels a point, where the grid would put dots every 40 pixels.
    let first = (0 ..< 4).map { index in
      bytes[index]
    }
    var differing = 0
    for pixel in 0 ..< image.width * image.height {
      for index in 0 ..< 4 where bytes[pixel * 4 + index] != first[index] {
        differing += 1
      }
    }
    #expect(image.width == 160)
    #expect(differing == 0)
  }
}

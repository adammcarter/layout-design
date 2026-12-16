import CoreBehaviour
import CoreDiagram
import CoreGraphics

public extension ScenePicture {
  /// A picture of the part of the canvas inside the rectangle, in the scene's own points, at
  /// the scale: the canvas colour over all of it, then the painter's grid, if it has one, then the
  /// scene as the painter paints it, its marks included, each figure with its picture, so it is
  /// what painting the canvas live shows there, in the scene's area or past it. Nil when the scale
  /// is not a positive number, the rectangle has no finite area, or the picture cannot be made.
  static func image(
    of scene: DiagramScene,
    in rect: CGRect,
    scale: Double,
    painter: ScenePainter,
    pictures: [ItemIdentifier: FigurePicture] = [:],
  ) -> CGImage? {
    guard scale.isFinite, scale > 0, !rect.isNull, !rect.isInfinite, !rect.isEmpty else {
      return nil
    }

    let width = wholePixels(ofPoints: rect.width, scale: scale)
    let height = wholePixels(ofPoints: rect.height, scale: scale)
    guard
      let space = CGColorSpace(name: CGColorSpace.sRGB),
      let context = CGContext(
        data: nil,
        width: width,
        height: height,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: space,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue,
      )
    else {
      return nil
    }

    // Every pixel, the last row and column too when the rectangle ends inside them.
    context.setFillColor(painter.canvasColor)
    context.fill(CGRect(x: 0, y: 0, width: width, height: height))
    context.translateBy(x: 0, y: Double(height))
    context.scaleBy(x: scale, y: -scale)
    context.translateBy(x: -rect.minX, y: -rect.minY)
    painter.paintGrid(across: rect, in: context)
    painter.paint(scene, in: context, pictures: pictures)
    return context.makeImage()
  }

  /// The pixels a side of so many points has at the scale, rounded up, but a side that is a
  /// whole number of pixels, short of the arithmetic's last digits, is exactly that many.
  private static func wholePixels(
    ofPoints points: Double,
    scale: Double,
  ) -> Int {
    let pixels = points * scale
    let whole = pixels.rounded()
    return Int(abs(pixels - whole) < 0.0001 ? whole : pixels.rounded(.up))
  }
}

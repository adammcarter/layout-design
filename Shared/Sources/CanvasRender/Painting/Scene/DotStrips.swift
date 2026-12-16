import CoreGraphics

/// Rows of the grid's dots drawn once at the device's pixels, each strip a number of dots long,
/// for the painter to stamp along a row: a round dot of the diameter every spacing, in pixels,
/// the first dot's centre half the strip's height in from its left end.
final class DotStrips {
  /// The strip lengths, longest first, that a run is stamped with.
  static let lengths = [64, 16, 4, 1]

  /// The strips' height in pixels: the dot with a pixel to spare all round.
  let side: Int

  private let diameter: Double
  private let spacing: Double
  private let color: CGColor
  private var made: [Int: CGImage] = [:]

  init(
    diameter: Double,
    spacing: Double,
    color: CGColor,
  ) {
    self.diameter = diameter
    self.spacing = spacing
    self.color = color
    side = Int(diameter.rounded(.up)) + 2
  }

  /// The strip of so many dots, made the first time it is asked for; nil when it cannot be made.
  func image(of length: Int) -> CGImage? {
    if let image = made[length] {
      return image
    }

    let width = side + Int((Double(length - 1) * spacing).rounded(.up))
    guard
      let space = CGColorSpace(name: CGColorSpace.sRGB),
      let context = CGContext(
        data: nil,
        width: width,
        height: side,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: space,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue,
      )
    else {
      return nil
    }

    let centre = Double(side) / 2
    context.setFillColor(color)
    for index in 0 ..< length {
      context.fillEllipse(in: CGRect(
        x: centre + Double(index) * spacing - diameter / 2,
        y: centre - diameter / 2,
        width: diameter,
        height: diameter,
      ))
    }
    let image = context.makeImage()
    made[length] = image
    return image
  }
}

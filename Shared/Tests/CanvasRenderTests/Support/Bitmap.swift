import CoreGraphics
import Foundation
import ImageIO
import Testing

/// One pixel's sRGB components, 0 to 255, premultiplied by alpha.
struct Pixel: Equatable, CustomStringConvertible {
  let red: Int
  let green: Int
  let blue: Int
  let alpha: Int

  var description: String {
    "rgba(\(red), \(green), \(blue), \(alpha))"
  }

  /// The pixel an opaque colour paints.
  init(_ color: CGColor) {
    let components = color.components ?? []
    let values = components.map { component in
      Int((component * 255).rounded())
    }
    red = values.first ?? 0
    green = values.count > 2 ? values[1] : red
    blue = values.count > 2 ? values[2] : red
    alpha = values.last ?? 255
  }

  init(
    red: Int,
    green: Int,
    blue: Int,
    alpha: Int,
  ) {
    self.red = red
    self.green = green
    self.blue = blue
    self.alpha = alpha
  }

  /// Equal within a small allowance for colour rounding.
  func isClose(
    to other: Pixel,
    allowance: Int = 2,
  ) -> Bool {
    zip([red, green, blue, alpha], [other.red, other.green, other.blue, other.alpha])
      .allSatisfy { mine, theirs in
        abs(mine - theirs) <= allowance
      }
  }
}

/// RGBA pixels in memory, row 0 at the top, read from a picture or painted into directly.
struct Bitmap {
  let width: Int
  let height: Int
  private(set) var bytes: [UInt8]

  /// A transparent bitmap of the given size.
  init(
    width: Int,
    height: Int,
  ) {
    self.width = width
    self.height = height
    bytes = Array(repeating: 0, count: width * height * 4)
  }

  /// The pixels of a PNG.
  init(png: Data) throws {
    let source = try #require(CGImageSourceCreateWithData(png as CFData, nil))
    let image = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
    self.init(width: image.width, height: image.height)
    try draw { context in
      context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
    }
  }

  /// Draws into the bitmap; the context has its origin at the bottom-left.
  mutating func draw(_ body: (CGContext) throws -> Void) throws {
    let width = width
    let height = height
    let space = try #require(CGColorSpace(name: CGColorSpace.sRGB))
    try bytes.withUnsafeMutableBytes { buffer in
      let context = try #require(
        CGContext(
          data: buffer.baseAddress,
          width: width,
          height: height,
          bitsPerComponent: 8,
          bytesPerRow: width * 4,
          space: space,
          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue,
        ),
      )
      try body(context)
    }
  }

  /// Draws into the bitmap in points with the origin at the top-left and y growing down.
  mutating func drawFlipped(_ body: (CGContext) throws -> Void) throws {
    let height = height
    try draw { context in
      context.translateBy(x: 0, y: Double(height))
      context.scaleBy(x: 1, y: -1)
      try body(context)
    }
  }

  /// The pixel at the column and row, counted from the top-left.
  func pixel(
    x: Int,
    y: Int,
  ) -> Pixel {
    let start = (y * width + x) * 4
    return Pixel(
      red: Int(bytes[start]),
      green: Int(bytes[start + 1]),
      blue: Int(bytes[start + 2]),
      alpha: Int(bytes[start + 3]),
    )
  }

  /// How many pixels inside the rectangle are not fully transparent.
  func paintedCount(in rect: CGRect) -> Int {
    var count = 0
    for y in Int(rect.minY) ..< Int(rect.maxY) {
      for x in Int(rect.minX) ..< Int(rect.maxX) where pixel(x: x, y: y).alpha > 0 {
        count += 1
      }
    }
    return count
  }
}

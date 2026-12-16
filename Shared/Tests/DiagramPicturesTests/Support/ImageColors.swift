import CoreGraphics
import Testing

/// What an image holds, read back pixel by pixel.
enum ImageColors {
  /// How many pixels differ from the top-left one: zero for a picture of one colour all over.
  static func pixelsUnlikeTheCorner(of image: CGImage) throws -> Int {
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

    var differing = 0
    for pixel in 0 ..< image.width * image.height {
      let isLikeCorner = (0 ..< 4).allSatisfy { index in
        bytes[pixel * 4 + index] == bytes[index]
      }
      if !isLikeCorner {
        differing += 1
      }
    }
    return differing
  }
}

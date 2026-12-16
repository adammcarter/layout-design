import CoreGraphics
import Foundation
import Testing

/// What a test needs to know about a PDF: its pages, its page size, whether it holds any
/// bitmaps, and whether its background is see-through.
struct PDFInspection {
  let pageCount: Int
  let mediaBox: CGRect
  let imageCount: Int
  let cornerAlpha: UInt8
  /// The mean brightness, 0 to 1, of every pixel the PDF draws on.
  let inkBrightness: Double

  init(_ data: Data) throws {
    let provider = try #require(CGDataProvider(data: data as CFData))
    let document = try #require(CGPDFDocument(provider))
    let page = try #require(document.page(at: 1))
    let pageDictionary = try #require(page.dictionary)

    pageCount = document.numberOfPages
    mediaBox = page.getBoxRect(.mediaBox)

    var resources: CGPDFDictionaryRef?
    if CGPDFDictionaryGetDictionary(pageDictionary, "Resources", &resources), let resources {
      imageCount = Self.countImages(in: resources, depth: 0)
    } else {
      imageCount = 0
    }

    let pixels = try Self.pixels(of: page, size: mediaBox.size)
    cornerAlpha = pixels[3]
    inkBrightness = Self.inkBrightness(of: pixels)
  }

  private static func countImages(
    in resources: CGPDFDictionaryRef,
    depth: Int,
  ) -> Int {
    guard depth < 8 else {
      return 0
    }

    var count = 0
    for key in ["XObject", "Pattern"] {
      for stream in streams(in: resources, key: key) {
        guard let dictionary = CGPDFStreamGetDictionary(stream) else {
          continue
        }
        var subtype: UnsafePointer<CChar>?
        if CGPDFDictionaryGetName(dictionary, "Subtype", &subtype), let subtype,
           String(cString: subtype) == "Image"
        {
          count += 1
        }
        var inner: CGPDFDictionaryRef?
        if CGPDFDictionaryGetDictionary(dictionary, "Resources", &inner), let inner {
          count += countImages(in: inner, depth: depth + 1)
        }
      }
    }
    return count
  }

  private static func streams(
    in resources: CGPDFDictionaryRef,
    key: String,
  ) -> [CGPDFStreamRef] {
    var group: CGPDFDictionaryRef?
    guard CGPDFDictionaryGetDictionary(resources, key, &group), let group else {
      return []
    }

    let found = PDFStreamList()
    withExtendedLifetime(found) {
      CGPDFDictionaryApplyFunction(
        group,
        { _, object, info in
          guard let info else {
            return
          }
          var stream: CGPDFStreamRef?
          if CGPDFObjectGetValue(object, .stream, &stream), let stream {
            Unmanaged<PDFStreamList>.fromOpaque(info).takeUnretainedValue().streams.append(stream)
          }
        },
        Unmanaged.passUnretained(found).toOpaque(),
      )
    }
    return found.streams
  }

  private static func inkBrightness(of pixels: [UInt8]) -> Double {
    var total = 0.0
    var count = 0
    for start in stride(from: 0, to: pixels.count, by: 4) where pixels[start + 3] > 0 {
      let alpha = Double(pixels[start + 3])
      let sum = Double(pixels[start]) + Double(pixels[start + 1]) + Double(pixels[start + 2])
      total += sum / (3 * alpha)
      count += 1
    }
    return count == 0 ? 0 : total / Double(count)
  }

  private static func pixels(
    of page: CGPDFPage,
    size: CGSize,
  ) throws -> [UInt8] {
    let width = max(1, Int(size.width.rounded(.up)))
    let height = max(1, Int(size.height.rounded(.up)))
    var pixels = [UInt8](repeating: 0, count: width * height * 4)

    try pixels.withUnsafeMutableBytes { buffer in
      let context = try #require(
        CGContext(
          data: buffer.baseAddress,
          width: width,
          height: height,
          bitsPerComponent: 8,
          bytesPerRow: width * 4,
          space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue,
        ),
      )
      context.drawPDFPage(page)
    }
    return pixels
  }
}

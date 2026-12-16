import CoreGraphics
import Foundation
import Testing

/// One-page PDFs made with Core Graphics, to hand a figure as its picture.
enum FigurePDF {
  /// A page with the media box, drawn by the body in the page's own units, y growing up.
  static func page(
    box: CGRect,
    draw: (CGContext) -> Void,
  ) throws -> Data {
    let data = NSMutableData()
    let consumer = try #require(CGDataConsumer(data: data as CFMutableData))
    var mediaBox = box
    let context = try #require(CGContext(consumer: consumer, mediaBox: &mediaBox, nil))
    context.beginPDFPage(nil)
    draw(context)
    context.endPDFPage()
    context.closePDF()
    return data as Data
  }

  /// A page the size given, one solid colour all over.
  static func solid(
    width: Double,
    height: Double,
    color: CGColor = CGColor(srgbRed: 1, green: 0, blue: 0, alpha: 1),
    origin: CGPoint = .zero,
  ) throws -> Data {
    let box = CGRect(origin: origin, size: CGSize(width: width, height: height))
    return try page(box: box) { context in
      context.setFillColor(color)
      context.fill(box)
    }
  }

  /// A page whose top half is blue and bottom half red, as the page itself has them.
  static func halves(
    width: Double,
    height: Double,
  ) throws -> Data {
    try page(box: CGRect(x: 0, y: 0, width: width, height: height)) { context in
      context.setFillColor(CGColor(srgbRed: 1, green: 0, blue: 0, alpha: 1))
      context.fill(CGRect(x: 0, y: 0, width: width, height: height / 2))
      context.setFillColor(CGColor(srgbRed: 0, green: 0, blue: 1, alpha: 1))
      context.fill(CGRect(x: 0, y: height / 2, width: width, height: height / 2))
    }
  }

  /// A square page with only a thin black line from corner to corner.
  static func diagonal(side: Double) throws -> Data {
    try page(box: CGRect(x: 0, y: 0, width: side, height: side)) { context in
      context.setStrokeColor(CGColor(gray: 0, alpha: 1))
      context.setLineWidth(1)
      context.move(to: .zero)
      context.addLine(to: CGPoint(x: side, y: side))
      context.strokePath()
    }
  }
}

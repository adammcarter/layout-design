import CoreGraphics
import Foundation
import Testing

/// A one-page PDF of one solid colour, made with Core Graphics, to hand a figure as its picture.
enum FigurePDFPage {
  static func solid(
    width: Double,
    height: Double,
  ) throws -> Data {
    let data = NSMutableData()
    let consumer = try #require(CGDataConsumer(data: data as CFMutableData))
    var box = CGRect(x: 0, y: 0, width: width, height: height)
    let context = try #require(CGContext(consumer: consumer, mediaBox: &box, nil))
    context.beginPDFPage(nil)
    context.setFillColor(CGColor(srgbRed: 1, green: 0, blue: 0, alpha: 1))
    context.fill(box)
    context.endPDFPage()
    context.closePDF()
    return data as Data
  }
}

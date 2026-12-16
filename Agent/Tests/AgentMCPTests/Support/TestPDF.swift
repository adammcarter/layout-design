import CoreGraphics
import Foundation

/// One-page PDFs made with Core Graphics, to stand in for what Mermaid draws.
enum TestPDF {
  /// A page the size given, solid blue all over; empty data if Core Graphics cannot make it.
  static func solid(
    width: Double,
    height: Double,
  ) -> Data {
    let data = NSMutableData()
    var box = CGRect(x: 0, y: 0, width: width, height: height)
    guard
      let consumer = CGDataConsumer(data: data as CFMutableData),
      let context = CGContext(consumer: consumer, mediaBox: &box, nil)
    else {
      return Data()
    }

    context.beginPDFPage(nil)
    context.setFillColor(CGColor(srgbRed: 0, green: 0, blue: 1, alpha: 1))
    context.fill(box)
    context.endPDFPage()
    context.closePDF()
    return data as Data
  }
}

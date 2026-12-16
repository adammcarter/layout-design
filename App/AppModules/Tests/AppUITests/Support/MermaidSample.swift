import CoreDiagram
import CoreGeometry
import CoreGraphics
import Foundation
import MermaidRender
import Testing

/// Figures and finished pictures for the tests of a window's pictures.
enum MermaidSample {
  /// A Mermaid figure with the id and text, placed by a person at the point.
  static func figure(
    _ id: String,
    source: String = "graph TD; a --> b",
    notation: String = "mermaid",
    at point: Point = Point(x: 0, y: 200),
  ) throws -> DiagramFigure {
    try DiagramFigure(
      id: ItemIdentifier(validating: id),
      title: "",
      notation: FigureNotation(validating: notation),
      source: source,
      position: DiagramPosition(point: point, isPlacedByPerson: true),
      size: Size(width: 200, height: 120),
    )
  }

  /// A finished picture: a one-page PDF of the width, filled with one colour, so pictures of
  /// different widths hold different bytes.
  static func picture(width: Double = 200) throws -> MermaidPicture {
    let data = NSMutableData()
    let consumer = try #require(CGDataConsumer(data: data as CFMutableData))
    var box = CGRect(x: 0, y: 0, width: width, height: 100)
    let context = try #require(CGContext(consumer: consumer, mediaBox: &box, nil))
    context.beginPDFPage(nil)
    context.setFillColor(CGColor(srgbRed: 0, green: 0, blue: 1, alpha: 1))
    context.fill(box)
    context.endPDFPage()
    context.closePDF()
    return MermaidPicture(pdf: data as Data, width: width, height: 100)
  }
}

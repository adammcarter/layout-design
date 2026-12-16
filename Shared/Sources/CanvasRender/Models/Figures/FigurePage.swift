import CoreGraphics
import Foundation

/// A PDF handed in for a figure, parsed once: its bytes and its first page. Equal to another
/// holding the same bytes.
final class FigurePage: Equatable {
  /// The PDF as it was handed in.
  let pdf: Data

  /// The PDF's first page; none when the bytes hold no page.
  let page: CGPDFPage?

  init(pdf: Data) {
    self.pdf = pdf
    page = CGDataProvider(data: pdf as CFData)
      .flatMap(CGPDFDocument.init)
      .flatMap { document in
        document.page(at: 1)
      }
  }

  static func == (
    lhs: FigurePage,
    rhs: FigurePage,
  ) -> Bool {
    lhs === rhs || lhs.pdf == rhs.pdf
  }
}

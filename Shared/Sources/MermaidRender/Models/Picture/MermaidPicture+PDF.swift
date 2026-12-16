import CoreGraphics
import Foundation

extension MermaidPicture {
  /// A picture whose size is read from the PDF's own page, so the two always agree.
  init(reading pdf: Data) throws(MermaidRenderError) {
    guard
      let provider = CGDataProvider(data: pdf as CFData),
      let document = CGPDFDocument(provider),
      document.numberOfPages == 1,
      let page = document.page(at: 1)
    else {
      throw .webViewFailed(reason: "The web view did not make a one-page PDF.")
    }

    let box = page.getBoxRect(.mediaBox)
    guard box.width > 0, box.height > 0 else {
      throw .cannotDraw(message: "Mermaid drew an empty picture.")
    }
    self.init(pdf: pdf, width: box.width, height: box.height)
  }
}

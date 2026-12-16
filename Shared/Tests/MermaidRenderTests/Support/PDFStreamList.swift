import CoreGraphics

/// Collects the streams a C callback finds while walking a PDF dictionary.
final class PDFStreamList {
  var streams: [CGPDFStreamRef] = []
}

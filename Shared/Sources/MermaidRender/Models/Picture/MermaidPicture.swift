import Foundation

/// A finished Mermaid drawing: a one-page vector PDF with a transparent background.
public struct MermaidPicture: Sendable, Equatable {
  /// The PDF, one page, exactly `width` by `height` points.
  public let pdf: Data
  /// The picture's natural width, in points.
  public let width: Double
  /// The picture's natural height, in points.
  public let height: Double

  /// Makes a picture from a PDF and its page size.
  public init(
    pdf: Data,
    width: Double,
    height: Double,
  ) {
    self.pdf = pdf
    self.width = width
    self.height = height
  }
}

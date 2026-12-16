import CoreGraphics
import Foundation

/// The picture a figure's card shows, handed in from outside by the figure's id: one PDF page
/// drawn, a message saying why there is none, or nothing yet.
///
/// A drawn picture parses its PDF once, when it is made, and keeps the parsed page, so a scene
/// painted again and again (during a drag or a pinch) never parses it again. Keep the value, not
/// the data. It is not `Sendable`, since a parsed PDF page is not: make it where it is painted.
public struct FigurePicture: Equatable {
  /// What the card shows.
  enum Content: Equatable {
    case drawn(FigurePage)
    case failed(String)
    case pending
  }

  /// What the card shows.
  let content: Content

  /// Nothing to show yet: the card's picture area is left empty. A figure with no picture handed in
  /// is drawn as pending.
  public static var pending: FigurePicture {
    FigurePicture(content: .pending)
  }

  /// The first page of the PDF, drawn as vectors, fitted whole inside the card's picture area and
  /// centred there. Data that holds no PDF page leaves the area empty.
  public static func drawn(_ pdf: Data) -> FigurePicture {
    FigurePicture(content: .drawn(FigurePage(pdf: pdf)))
  }

  /// A message, such as why the source could not be drawn, wrapped and cut to the card's picture
  /// area.
  public static func failed(_ message: String) -> FigurePicture {
    FigurePicture(content: .failed(message))
  }
}

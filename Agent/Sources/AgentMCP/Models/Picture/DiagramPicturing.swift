import CoreDiagram
import Foundation

/// Draws a diagram as a picture.
protocol DiagramPicturing: Sendable {
  /// The width and height in points of a picture of the whole diagram, or of the part round
  /// the items in the focus, known before it is drawn; nil when it cannot be drawn.
  func pointSize(
    of diagram: Diagram,
    focus: Set<ItemIdentifier>?,
  ) -> (width: Double, height: Double)?

  /// A PNG of the whole diagram, or of the part round the items in the focus, at so many
  /// pixels to a point, with each Mermaid block's card showing its picture by the block's id;
  /// nil when it cannot be drawn.
  func picture(
    of diagram: Diagram,
    focus: Set<ItemIdentifier>?,
    scale: Double,
    pictures: [ItemIdentifier: BlockPicture],
  ) -> DiagramPicture?
}

/// A PNG and its size in pixels.
struct DiagramPicture: Equatable {
  let png: Data
  let width: Int
  let height: Int
}

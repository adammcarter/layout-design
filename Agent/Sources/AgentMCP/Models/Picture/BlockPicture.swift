import Foundation

/// What a Mermaid block's card shows in a picture of the diagram: the drawing Mermaid made of
/// its text, or a sentence saying why there is none.
enum BlockPicture: Equatable, Sendable {
  /// A one-page PDF of the drawing.
  case drawn(pdf: Data)

  /// Why the block could not be drawn.
  case failed(String)
}

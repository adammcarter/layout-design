import CoreDiagram
import CoreGeometry

/// Something drawn that Tidy Up's block keeps room from: a shape's frame or a note's card.
struct TidyObstacle {
  /// The shape or note.
  let item: ItemIdentifier

  /// Its frame or card.
  let frame: Rect

  /// Whether it is a note's card, which keeps only the notes' own room.
  let isCard: Bool
}

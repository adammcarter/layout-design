import CoreDiagram
import CoreGeometry

/// One note as the drawing layer draws it: a paper card with its text broken into lines.
public struct SceneNote: Equatable, Hashable, Sendable {
  /// The note's identifier in the diagram.
  public var id: ItemIdentifier

  /// The card.
  public var frame: Rect

  /// The note's text, one entry for each line that has words, in drawing order.
  public var texts: [SceneText]

  /// The line to the item the note is pinned to; none when the note is not pinned, or when
  /// its card lies over the item.
  public var pin: ScenePin?

  /// Whether the note is selected, which the canvas shows with a ring round its card. False
  /// unless the scene is marked with `DiagramScene.selecting(_:)`.
  public var isSelected: Bool

  /// Creates a value from every one of its fields; a note is not selected unless it says so.
  public init(
    id: ItemIdentifier,
    frame: Rect,
    texts: [SceneText],
    pin: ScenePin?,
    isSelected: Bool = false,
  ) {
    self.id = id
    self.frame = frame
    self.texts = texts
    self.pin = pin
    self.isSelected = isSelected
  }
}

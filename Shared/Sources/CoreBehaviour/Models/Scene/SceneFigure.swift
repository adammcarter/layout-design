import CoreDiagram
import CoreGeometry

/// One figure as the drawing layer draws it: a card holding a picture handed in from outside, with
/// the figure's title in a strip on top when it has one.
public struct SceneFigure: Equatable, Hashable, Sendable {
  /// The figure's identifier in the diagram, which names its picture.
  public var id: ItemIdentifier

  /// The card.
  public var frame: Rect

  /// Where the picture is drawn inside the card, at the figure's size.
  public var pictureFrame: Rect

  /// The title, one line cut to the card's width; none when the figure has no title.
  public var title: SceneText?

  /// Whether the figure is selected, which the canvas shows with a ring round its card. False
  /// unless the scene is marked with `DiagramScene.selecting(_:)`.
  public var isSelected: Bool

  /// Creates a value from every one of its fields; a figure is not selected unless it says so.
  public init(
    id: ItemIdentifier,
    frame: Rect,
    pictureFrame: Rect,
    title: SceneText?,
    isSelected: Bool = false,
  ) {
    self.id = id
    self.frame = frame
    self.pictureFrame = pictureFrame
    self.title = title
    self.isSelected = isSelected
  }
}

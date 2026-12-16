import CoreDiagram
import CoreGeometry

/// An icon the drawing layer draws, in the colour given.
public struct SceneIcon: Equatable, Hashable, Sendable {
  /// Which icon to draw.
  public var icon: DiagramIcon

  /// The colour to draw it in; none when the diagram saves none.
  public var color: DiagramColor?

  /// Where the icon is drawn.
  public var frame: Rect

  /// Creates a value from every one of its fields.
  public init(
    icon: DiagramIcon,
    color: DiagramColor?,
    frame: Rect,
  ) {
    self.icon = icon
    self.color = color
    self.frame = frame
  }
}

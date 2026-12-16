import CoreDiagram
import CoreGeometry

/// A badge the drawing layer draws, its frame including the padding around its text.
public struct SceneBadge: Equatable, Hashable, Sendable {
  /// The badge's words.
  public var text: String

  /// The badge's colour.
  public var color: DiagramColor

  /// Where the badge is drawn, padding included.
  public var frame: Rect

  /// Creates a value from every one of its fields.
  public init(
    text: String,
    color: DiagramColor,
    frame: Rect,
  ) {
    self.text = text
    self.color = color
    self.frame = frame
  }
}

import CoreGeometry

/// A connector's label as the drawing layer draws it: text in a pill on the canvas colour.
public struct SceneLabel: Equatable, Hashable, Sendable {
  /// The pill behind the text, padding included.
  public var frame: Rect

  /// How rounded the pill's corners are.
  public var cornerRadius: Double

  /// The lines of text, in drawing order.
  public var texts: [SceneText]

  /// Creates a value from every one of its fields.
  public init(
    frame: Rect,
    cornerRadius: Double,
    texts: [SceneText],
  ) {
    self.frame = frame
    self.cornerRadius = cornerRadius
    self.texts = texts
  }
}

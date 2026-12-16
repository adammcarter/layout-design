import CoreGeometry

/// A line of text the drawing layer draws.
public struct SceneText: Equatable, Hashable, Sendable {
  /// The words.
  public var text: String

  /// What the text is, which decides its font.
  public var role: TextRole

  /// Where the text is drawn; a frame narrower than the measured text means the text is cut
  /// short to fit.
  public var frame: Rect

  /// Whether the text is centred in its line, rather than left-aligned.
  public var isCentered: Bool

  /// Whether the text is drawn struck through.
  public var isStruckThrough: Bool

  /// Creates a value from every one of its fields.
  public init(
    text: String,
    role: TextRole,
    frame: Rect,
    isCentered: Bool,
    isStruckThrough: Bool,
  ) {
    self.text = text
    self.role = role
    self.frame = frame
    self.isCentered = isCentered
    self.isStruckThrough = isStruckThrough
  }
}

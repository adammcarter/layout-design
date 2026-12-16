import CoreDiagram
import CoreGeometry

/// The system's text control the canvas puts over an item whose text is being edited in place,
/// as plain numbers: where the text it holds lies in the scene's units, what it holds, and how
/// it lays out. The painter draws the text itself; the control lays its own out in the same
/// place, so its caret and selection fall on the painted glyphs.
public struct SceneTextEditor: Equatable, Hashable, Sendable {
  /// The shape, note or connector whose text is being edited.
  public var item: ItemIdentifier

  /// Where the text lies, in the scene's units: for one line, the painted line from its first
  /// glyph's left edge, as wide as the whole text and one line high; for a note, the room its
  /// lines wrap in, from the top of the first.
  public var frame: Rect

  /// The text as it is now.
  public var text: String

  /// What the text is, which decides its font and colour, as the painter draws it.
  public var role: TextRole

  /// Whether the text may hold several lines, as a note's does, wrapped at the frame's width.
  public var allowsLineBreaks: Bool

  /// The room between one line and the next.
  public var lineGap: Double

  /// Creates a value from every one of its fields.
  public init(
    item: ItemIdentifier,
    frame: Rect,
    text: String,
    role: TextRole,
    allowsLineBreaks: Bool,
    lineGap: Double,
  ) {
    self.item = item
    self.frame = frame
    self.text = text
    self.role = role
    self.allowsLineBreaks = allowsLineBreaks
    self.lineGap = lineGap
  }
}

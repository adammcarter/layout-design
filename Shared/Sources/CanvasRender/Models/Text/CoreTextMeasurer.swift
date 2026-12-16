import CoreBehaviour
import CoreGeometry
import CoreGraphics

/// Measures text with the real fonts the painter draws it in: one line, no wrapping.
public struct CoreTextMeasurer: TextMeasuring {
  /// Creates a measurer.
  public init() {}

  /// The size of the text on one line in its role's font; empty text is zero wide.
  public func size(
    of text: String,
    role: TextRole,
  ) -> Size {
    let line = TextStyle.line(
      text,
      role: role,
      color: CGColor(gray: 0, alpha: 1),
    )
    return Size(
      width: text.isEmpty ? 0 : TextStyle.width(of: line),
      height: TextStyle.lineHeight(of: role),
    )
  }
}

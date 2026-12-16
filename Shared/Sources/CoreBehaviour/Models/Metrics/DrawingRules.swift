import CoreDiagram

/// How stored values are drawn where the drawing differs from what is stored.
///
/// Each rule is one small function, so any of them can be changed here alone. Everything else
/// passes stored values through untouched, and a colour that is not stored stays not stored:
/// the painter draws the app's own.
enum DrawingRules {
  /// Rule 1: the icon is drawn in the stored outline colour at full opacity; with no
  /// outline colour stored it has none either.
  static func iconColor(for shape: DiagramShape) -> DiagramColor? {
    var color = shape.outline.color
    color?.opacity = 1
    return color
  }
}

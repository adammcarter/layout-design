/// The outline a shape is drawn with.
public enum ShapeForm: Equatable, Hashable, Sendable {
  /// A rectangle, with corners rounded by the shape's corner radius.
  case rectangle

  /// An ellipse.
  case ellipse

  /// A diamond.
  case diamond

  /// A frame, the only form that holds other shapes.
  case frame

  /// Text with no outline.
  case textOnly
}

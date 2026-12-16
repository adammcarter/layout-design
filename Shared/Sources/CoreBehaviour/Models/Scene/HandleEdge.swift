/// Which of a box's eight resize handles: a corner or the middle of a side.
public enum HandleEdge: CaseIterable, Equatable, Hashable, Sendable {
  /// The top-left corner.
  case topLeft

  /// The middle of the top side.
  case top

  /// The top-right corner.
  case topRight

  /// The middle of the right side.
  case right

  /// The bottom-right corner.
  case bottomRight

  /// The middle of the bottom side.
  case bottom

  /// The bottom-left corner.
  case bottomLeft

  /// The middle of the left side.
  case left

  /// Which side of the box the handle moves across: -1 the left, 1 the right, 0 neither.
  var across: Double {
    switch self {
    case .topLeft,
         .left,
         .bottomLeft:
      -1
    case .top,
         .bottom:
      0
    case .topRight,
         .right,
         .bottomRight:
      1
    }
  }

  /// Which side of the box the handle moves down: -1 the top, 1 the bottom, 0 neither.
  var down: Double {
    switch self {
    case .topLeft,
         .top,
         .topRight:
      -1
    case .left,
         .right:
      0
    case .bottomLeft,
         .bottom,
         .bottomRight:
      1
    }
  }
}

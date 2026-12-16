/// The edge or middle the Arrange menu's Align lines the selection up on.
public enum AlignLine: Hashable, Sendable, CaseIterable {
  /// Every left edge on the leftmost left edge.
  case left

  /// Every middle across on the middle across of the selection's bounds.
  case centre

  /// Every right edge on the rightmost right edge.
  case right

  /// Every top edge on the topmost top edge.
  case top

  /// Every middle down on the middle down of the selection's bounds.
  case middle

  /// Every bottom edge on the lowest bottom edge.
  case bottom
}

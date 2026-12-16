/// The way the Arrange menu's Distribute spaces the selection out evenly.
public enum DistributeAxis: Hashable, Sendable, CaseIterable {
  /// Across: equal gaps between the right edge of one item and the left edge of the next.
  case horizontal

  /// Down: equal gaps between the bottom edge of one item and the top edge of the next.
  case vertical
}

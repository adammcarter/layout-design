import CoreGeometry

public extension Arrangement {
  /// The gap an arrangement keeps between two boxes side by side in one layer.
  static let boxGap = ArrangementMetrics.boxGap

  /// The gap an arrangement keeps between one layer and the next, when no label needs more.
  static let layerGap = ArrangementMetrics.rankGap

  /// The gap an arrangement keeps between one layer and the next for a link between them
  /// whose label takes the room given, zero for none: the plain layer gap, or the label's room
  /// along the flow with clear room at each end when that is more.
  static func layerGap(
    label: Size,
    flow: ArrangementFlow,
  ) -> Double {
    let isDown = flow == .down
    let labels = label == .zero ? [] : [
      RankLabel(
        rank: 0,
        middle: 0,
        breadth: isDown ? label.width : label.height,
        depth: isDown ? label.height : label.width,
      ),
    ]
    return RankLabel.gaps(for: labels, rankCount: 1).first ?? layerGap
  }
}

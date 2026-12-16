import CoreGeometry

extension ArrangementFlow {
  /// From where to where across the flow a frame lies.
  func across(_ frame: Rect) -> ClosedRange<Double> {
    self == .down ? frame.minX ... frame.maxX : frame.minY ... frame.maxY
  }

  /// From where to where along the flow a frame lies.
  func along(_ frame: Rect) -> ClosedRange<Double> {
    self == .down ? frame.minY ... frame.maxY : frame.minX ... frame.maxX
  }

  /// Where across the flow the middle of a frame lies.
  func middle(of frame: Rect) -> Double {
    self == .down ? frame.center.x : frame.center.y
  }

  /// The frame moved across the flow.
  func moved(
    _ frame: Rect,
    across shift: Double,
  ) -> Rect {
    self == .down
      ? frame.offsetBy(horizontal: shift, vertical: 0)
      : frame.offsetBy(horizontal: 0, vertical: shift)
  }
}

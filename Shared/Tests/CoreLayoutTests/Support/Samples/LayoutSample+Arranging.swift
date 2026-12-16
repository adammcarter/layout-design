import CoreGeometry
import CoreLayout

extension LayoutSample {
  /// Each box's frame as the layout under test arranges the sample.
  func arranged(flowsDown: Bool) -> [Rect] {
    Arrangement(
      of: sizes.map { size in
        ArrangementBox(size: size)
      },
      joinedBy: links.map { link in
        ArrangementLink(from: link.from, to: link.to, label: link.label)
      },
      flow: flowsDown ? .down : .right,
    ).frames
  }
}

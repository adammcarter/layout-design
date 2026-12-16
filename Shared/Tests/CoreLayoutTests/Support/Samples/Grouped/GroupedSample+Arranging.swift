import CoreGeometry
import CoreLayout

extension GroupedSample {
  /// The room the app's groups keep round the boxes inside them: 16, and 24 more above for
  /// the title. The scene's tests hold the app to passing the same numbers.
  static let padding = ArrangementPadding(top: 40, left: 16, bottom: 16, right: 16)

  /// Each box's and each group's frame as the layout under test arranges the sample.
  func arranged(flowsDown: Bool) -> [Rect] {
    Arrangement(
      of: zip(sizes, containers).map { size, container in
        ArrangementBox(size: size, container: container)
      },
      joinedBy: links.map { link in
        ArrangementLink(from: link.from, to: link.to, label: link.label)
      },
      flow: flowsDown ? .down : .right,
      groupPadding: Self.padding,
    ).frames
  }
}

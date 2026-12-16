import CoreGeometry
import Testing

/// Boxes and the links between them, with where today's library puts the boxes when they
/// flow down and when they flow right, and the score of each placement.
struct LayoutSample: Sendable, CustomTestStringConvertible {
  /// The sample's name.
  let name: String

  /// Whether the sample was kept unseen while the layout was first tuned.
  let isHeldOut: Bool

  /// The size of each box.
  let sizes: [Size]

  /// The links between the boxes.
  let links: [SampleLink]

  /// Each box's frame as today's library places it, flowing down.
  let todayDown: [Rect]

  /// Each box's frame as today's library places it, flowing right.
  let todayRight: [Rect]

  /// The score of today's placement flowing down, counted beside today's library.
  let todayDownScore: LayoutScore

  /// The score of today's placement flowing right, counted beside today's library.
  let todayRightScore: LayoutScore

  var testDescription: String {
    name
  }

  /// Each box's frame as today's library places it.
  func today(flowsDown: Bool) -> [Rect] {
    flowsDown ? todayDown : todayRight
  }

  /// The score of today's placement, counted beside today's library.
  func todayScore(flowsDown: Bool) -> LayoutScore {
    flowsDown ? todayDownScore : todayRightScore
  }
}

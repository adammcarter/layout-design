import CoreGeometry
import Testing

/// Boxes, some of them groups that hold other boxes, and the links between them, with where
/// today's library puts every box and every group when they flow down and when they flow
/// right.
struct GroupedSample: Sendable, CustomTestStringConvertible {
  /// The sample's name.
  let name: String

  /// Whether the sample is kept unseen while the layout of groups is tuned.
  let isHeldOut: Bool

  /// The size of each box. A group that holds boxes has none of its own.
  let sizes: [Size]

  /// For each box, the place in the list of the group that holds it; none for a box that
  /// is in no group.
  let containers: [Int?]

  /// The links between the boxes. A link may start or end on a group.
  let links: [SampleLink]

  /// Each box's and each group's frame as today's library places it, flowing down.
  let todayDown: [Rect]

  /// Each box's and each group's frame as today's library places it, flowing right.
  let todayRight: [Rect]

  var testDescription: String {
    name
  }

  /// Each box's and each group's frame as today's library places it.
  func today(flowsDown: Bool) -> [Rect] {
    flowsDown ? todayDown : todayRight
  }

  /// The score of a placement of the sample's boxes and groups.
  func score(
    of frames: [Rect],
    flowsDown: Bool,
  ) -> GroupScore {
    GroupScore(frames: frames, containers: containers, links: links, flowsDown: flowsDown)
  }
}

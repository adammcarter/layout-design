import CoreGeometry
import CoreLayout

/// Small hand-made diagrams with groups, arranged by the layout under test with the app's
/// padding and scored by the same count as the grouped samples: crossings are those of the
/// straight lines between boxes that hold nothing, a link with a group at an end left out.
enum GroupFixture {
  static func box(
    in container: Int? = nil,
    width: Double = 120,
    height: Double = 44,
  ) -> ArrangementBox {
    ArrangementBox(size: Size(width: width, height: height), container: container)
  }

  static func group(in container: Int? = nil) -> ArrangementBox {
    ArrangementBox(size: .zero, container: container)
  }

  static func link(
    _ from: Int,
    _ end: Int,
  ) -> ArrangementLink {
    ArrangementLink(from: from, to: end)
  }

  /// The frames the layout gives, as they are, and their score.
  static func arranged(
    _ boxes: [ArrangementBox],
    _ links: [ArrangementLink],
    flow: ArrangementFlow,
  ) -> ArrangedFixture {
    let frames = Arrangement(
      of: boxes,
      joinedBy: links,
      flow: flow,
      groupPadding: GroupedSample.padding,
    ).frames
    let score = GroupScore(
      frames: frames,
      containers: boxes.map(\.container),
      links: links.map { link in
        SampleLink(from: link.from, to: link.to, label: link.label)
      },
      flowsDown: flow == .down,
    )
    return ArrangedFixture(frames: frames, score: score)
  }
}

/// A fixture as the layout arranges it.
struct ArrangedFixture {
  let frames: [Rect]
  let score: GroupScore

  /// How many pairs of lines between boxes that hold nothing cross.
  var crossings: Int {
    score.boxes.crossings
  }

  /// Whether every box lies inside its group and no group lies over or closer than the
  /// floor to what it does not hold.
  var isPlaced: Bool {
    score.outsideGroup == 0 && score.overGroups == 0
      && score.smallestGroupGap >= LayoutScore.gapFloor - 0.5
  }

  /// Where a box's middle lies across the flow.
  func across(
    _ box: Int,
    flow: ArrangementFlow,
  ) -> Double {
    flow == .down ? frames[box].center.x : frames[box].center.y
  }

  /// Where a box starts along the flow.
  func along(
    _ box: Int,
    flow: ArrangementFlow,
  ) -> Double {
    flow == .down ? frames[box].minY : frames[box].minX
  }
}

import CoreGeometry

// Frozen numbers: see `LayoutSample+All.swift` for where they come from.
extension LayoutSample {
  /// Four boxes with links that come back round.
  static let cycle = LayoutSample(
    name: "cycle",
    isHeldOut: false,
    sizes: [
      Size(width: 120, height: 44),
      Size(width: 120, height: 44),
      Size(width: 120, height: 44),
      Size(width: 120, height: 44),
    ],
    links: [
      SampleLink(from: 0, to: 1, label: Size(width: 54, height: 22)),
      SampleLink(from: 1, to: 2, label: Size(width: 61, height: 22)),
      SampleLink(from: 2, to: 0, label: Size(width: 54, height: 22)),
      SampleLink(from: 2, to: 3, label: .zero),
      SampleLink(from: 1, to: 0, label: Size(width: 54, height: 22)),
    ],
    todayDown: [
      Rect(x: 158, y: 314, width: 120, height: 44),
      Rect(x: 158, y: 0, width: 120, height: 44),
      Rect(x: 0, y: 146, width: 120, height: 44),
      Rect(x: 74, y: 230, width: 120, height: 44),
    ],
    todayRight: [
      Rect(x: 581, y: 89, width: 120, height: 44),
      Rect(x: 0, y: 89, width: 120, height: 44),
      Rect(x: 261, y: 0, width: 120, height: 44),
      Rect(x: 421, y: 43, width: 120, height: 44),
    ],
    todayDownScore: LayoutScore(
      overlaps: 0,
      crampedLabels: 0,
      crossings: 0,
      againstFlow: 1,
      smallestGap: 40,
      area: 99524,
      length: 1416,
    ),
    todayRightScore: LayoutScore(
      overlaps: 0,
      crampedLabels: 0,
      crossings: 0,
      againstFlow: 1,
      smallestGap: 40,
      area: 93233,
      length: 2124,
    ),
  )
}

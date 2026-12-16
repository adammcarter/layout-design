import CoreGeometry

// Frozen numbers: see `LayoutSample+All.swift` for where they come from.
extension LayoutSample {
  /// Two groups of three boxes with no link between the groups.
  static let twoParts = LayoutSample(
    name: "twoParts",
    isHeldOut: false,
    sizes: [
      Size(width: 120, height: 44),
      Size(width: 120, height: 44),
      Size(width: 120, height: 44),
      Size(width: 125, height: 44),
      Size(width: 120, height: 44),
      Size(width: 120, height: 44),
    ],
    links: [
      SampleLink(from: 0, to: 1, label: .zero),
      SampleLink(from: 1, to: 2, label: .zero),
      SampleLink(from: 3, to: 4, label: Size(width: 61, height: 22)),
      SampleLink(from: 4, to: 5, label: Size(width: 48, height: 22)),
      SampleLink(from: 3, to: 5, label: .zero),
    ],
    todayDown: [
      Rect(x: 0, y: 0, width: 120, height: 44),
      Rect(x: 0, y: 84, width: 120, height: 44),
      Rect(x: 0, y: 168, width: 120, height: 44),
      Rect(x: 183, y: 0, width: 125, height: 44),
      Rect(x: 165, y: 168, width: 120, height: 44),
      Rect(x: 185, y: 314, width: 120, height: 44),
    ],
    todayRight: [
      Rect(x: 5, y: 0, width: 120, height: 44),
      Rect(x: 165, y: 0, width: 120, height: 44),
      Rect(x: 325, y: 0, width: 120, height: 44),
      Rect(x: 0, y: 96, width: 125, height: 44),
      Rect(x: 325, y: 89, width: 120, height: 44),
      Rect(x: 573, y: 96, width: 120, height: 44),
    ],
    todayDownScore: LayoutScore(
      overlaps: 0,
      crampedLabels: 0,
      crossings: 0,
      againstFlow: 0,
      smallestGap: 40,
      area: 110_264,
      length: 837,
    ),
    todayRightScore: LayoutScore(
      overlaps: 0,
      crampedLabels: 0,
      crossings: 0,
      againstFlow: 0,
      smallestGap: 40,
      area: 97020,
      length: 1475,
    ),
  )
}

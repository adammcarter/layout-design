import CoreGeometry

// Frozen numbers: see `LayoutSample+All.swift` for where they come from.
extension LayoutSample {
  /// A chain of four with links that skip a box or two, and a side branch.
  static let skips = LayoutSample(
    name: "skips",
    isHeldOut: false,
    sizes: [
      Size(width: 120, height: 44),
      Size(width: 132, height: 44),
      Size(width: 120, height: 44),
      Size(width: 120, height: 44),
      Size(width: 120, height: 44),
    ],
    links: [
      SampleLink(from: 0, to: 1, label: Size(width: 93, height: 22)),
      SampleLink(from: 1, to: 2, label: Size(width: 93, height: 22)),
      SampleLink(from: 2, to: 3, label: Size(width: 93, height: 22)),
      SampleLink(from: 0, to: 3, label: Size(width: 93, height: 22)),
      SampleLink(from: 0, to: 4, label: .zero),
      SampleLink(from: 4, to: 3, label: Size(width: 61, height: 22)),
      SampleLink(from: 0, to: 2, label: Size(width: 61, height: 22)),
    ],
    todayDown: [
      Rect(x: 18, y: 0, width: 120, height: 44),
      Rect(x: 0, y: 154, width: 132, height: 44),
      Rect(x: 26, y: 300, width: 120, height: 44),
      Rect(x: 26, y: 446, width: 120, height: 44),
      Rect(x: 278, y: 154, width: 120, height: 44),
    ],
    todayRight: [
      Rect(x: 0, y: 4, width: 120, height: 44),
      Rect(x: 301, y: 0, width: 132, height: 44),
      Rect(x: 606, y: 7, width: 120, height: 44),
      Rect(x: 899, y: 7, width: 120, height: 44),
      Rect(x: 307, y: 152, width: 120, height: 44),
    ],
    todayDownScore: LayoutScore(
      overlaps: 0,
      crampedLabels: 0,
      crossings: 1,
      againstFlow: 0,
      smallestGap: 102,
      area: 195_020,
      length: 2198,
    ),
    todayRightScore: LayoutScore(
      overlaps: 0,
      crampedLabels: 0,
      crossings: 1,
      againstFlow: 0,
      smallestGap: 108,
      area: 199_724,
      length: 3613,
    ),
  )
}

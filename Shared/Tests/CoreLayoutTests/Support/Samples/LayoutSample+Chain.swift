import CoreGeometry

// Frozen numbers: see `LayoutSample+All.swift` for where they come from.
extension LayoutSample {
  /// Five boxes in a row, each joined to the next.
  static let chain = LayoutSample(
    name: "chain",
    isHeldOut: false,
    sizes: [
      Size(width: 120, height: 44),
      Size(width: 120, height: 44),
      Size(width: 120, height: 44),
      Size(width: 120, height: 44),
      Size(width: 120, height: 44),
    ],
    links: [
      SampleLink(from: 0, to: 1, label: Size(width: 42, height: 22)),
      SampleLink(from: 1, to: 2, label: .zero),
      SampleLink(from: 2, to: 3, label: Size(width: 42, height: 22)),
      SampleLink(from: 3, to: 4, label: .zero),
    ],
    todayDown: [
      Rect(x: 0, y: 0, width: 120, height: 44),
      Rect(x: 0, y: 146, width: 120, height: 44),
      Rect(x: 0, y: 230, width: 120, height: 44),
      Rect(x: 0, y: 376, width: 120, height: 44),
      Rect(x: 0, y: 460, width: 120, height: 44),
    ],
    todayRight: [
      Rect(x: 0, y: 0, width: 120, height: 44),
      Rect(x: 242, y: 0, width: 120, height: 44),
      Rect(x: 402, y: 0, width: 120, height: 44),
      Rect(x: 644, y: 0, width: 120, height: 44),
      Rect(x: 804, y: 0, width: 120, height: 44),
    ],
    todayDownScore: LayoutScore(
      overlaps: 0,
      crampedLabels: 0,
      crossings: 0,
      againstFlow: 0,
      smallestGap: 40,
      area: 60480,
      length: 460,
    ),
    todayRightScore: LayoutScore(
      overlaps: 0,
      crampedLabels: 0,
      crossings: 0,
      againstFlow: 0,
      smallestGap: 40,
      area: 40656,
      length: 804,
    ),
  )
}

import CoreGeometry

// Frozen numbers: see `LayoutSample+All.swift` for where they come from.
extension LayoutSample {
  /// One box joined to eight others, three of the links labelled.
  static let fanOut = LayoutSample(
    name: "fanOut",
    isHeldOut: false,
    sizes: [
      Size(width: 132, height: 44),
      Size(width: 168, height: 44),
      Size(width: 168, height: 44),
      Size(width: 168, height: 44),
      Size(width: 168, height: 44),
      Size(width: 168, height: 44),
      Size(width: 168, height: 44),
      Size(width: 168, height: 44),
      Size(width: 168, height: 44),
    ],
    links: [
      SampleLink(from: 0, to: 1, label: Size(width: 150, height: 22)),
      SampleLink(from: 0, to: 2, label: .zero),
      SampleLink(from: 0, to: 3, label: .zero),
      SampleLink(from: 0, to: 4, label: Size(width: 150, height: 22)),
      SampleLink(from: 0, to: 5, label: .zero),
      SampleLink(from: 0, to: 6, label: .zero),
      SampleLink(from: 0, to: 7, label: Size(width: 150, height: 22)),
      SampleLink(from: 0, to: 8, label: .zero),
    ],
    todayDown: [
      Rect(x: 636, y: 0, width: 132, height: 44),
      Rect(x: 0, y: 208, width: 168, height: 44),
      Rect(x: 125, y: 124, width: 168, height: 44),
      Rect(x: 333, y: 124, width: 168, height: 44),
      Rect(x: 611, y: 208, width: 168, height: 44),
      Rect(x: 736, y: 124, width: 168, height: 44),
      Rect(x: 944, y: 124, width: 168, height: 44),
      Rect(x: 1222, y: 208, width: 168, height: 44),
      Rect(x: 1347, y: 124, width: 168, height: 44),
    ],
    todayRight: [
      Rect(x: 0, y: 211, width: 132, height: 44),
      Rect(x: 420, y: 0, width: 168, height: 44),
      Rect(x: 212, y: 63, width: 168, height: 44),
      Rect(x: 212, y: 147, width: 168, height: 44),
      Rect(x: 420, y: 209, width: 168, height: 44),
      Rect(x: 212, y: 299, width: 168, height: 44),
      Rect(x: 212, y: 383, width: 168, height: 44),
      Rect(x: 420, y: 445, width: 168, height: 44),
      Rect(x: 212, y: 535, width: 168, height: 44),
    ],
    todayDownScore: LayoutScore(
      overlaps: 0,
      crampedLabels: 0,
      crossings: 0,
      againstFlow: 0,
      smallestGap: 40,
      area: 381_780,
      length: 4424,
    ),
    todayRightScore: LayoutScore(
      overlaps: 0,
      crampedLabels: 0,
      crossings: 0,
      againstFlow: 0,
      smallestGap: 40,
      area: 340_452,
      length: 3707,
    ),
  )
}

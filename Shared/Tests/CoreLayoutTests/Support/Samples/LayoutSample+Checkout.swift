import CoreGeometry

// Frozen numbers: see `LayoutSample+All.swift` for where they come from.
extension LayoutSample {
  /// Nine boxes shaped like a small system: a spine with branches off it.
  static let checkout = LayoutSample(
    name: "checkout",
    isHeldOut: false,
    sizes: [
      Size(width: 120, height: 44),
      Size(width: 120, height: 60),
      Size(width: 132, height: 60),
      Size(width: 120, height: 60),
      Size(width: 132, height: 60),
      Size(width: 120, height: 44),
      Size(width: 120, height: 44),
      Size(width: 120, height: 44),
      Size(width: 120, height: 44),
    ],
    links: [
      SampleLink(from: 0, to: 1, label: Size(width: 80, height: 22)),
      SampleLink(from: 1, to: 2, label: Size(width: 93, height: 22)),
      SampleLink(from: 2, to: 5, label: Size(width: 93, height: 22)),
      SampleLink(from: 2, to: 3, label: Size(width: 93, height: 22)),
      SampleLink(from: 2, to: 4, label: Size(width: 157, height: 22)),
      SampleLink(from: 4, to: 6, label: Size(width: 150, height: 22)),
      SampleLink(from: 6, to: 7, label: Size(width: 67, height: 22)),
      SampleLink(from: 6, to: 8, label: Size(width: 48, height: 22)),
      SampleLink(from: 1, to: 7, label: Size(width: 93, height: 22)),
      SampleLink(from: 2, to: 8, label: Size(width: 99, height: 22)),
    ],
    todayDown: [
      Rect(x: 470, y: 0, width: 120, height: 44),
      Rect(x: 470, y: 146, width: 120, height: 60),
      Rect(x: 187, y: 308, width: 132, height: 60),
      Rect(x: 206, y: 478, width: 120, height: 60),
      Rect(x: 378, y: 478, width: 132, height: 60),
      Rect(x: 0, y: 478, width: 120, height: 44),
      Rect(x: 384, y: 640, width: 120, height: 44),
      Rect(x: 470, y: 786, width: 120, height: 44),
      Rect(x: 310, y: 786, width: 120, height: 44),
    ],
    todayRight: [
      Rect(x: 0, y: 262, width: 120, height: 44),
      Rect(x: 280, y: 254, width: 120, height: 60),
      Rect(x: 573, y: 181, width: 132, height: 60),
      Rect(x: 966, y: 99, width: 120, height: 60),
      Rect(x: 966, y: 199, width: 132, height: 60),
      Rect(x: 966, y: 0, width: 120, height: 44),
      Rect(x: 1328, y: 207, width: 120, height: 44),
      Rect(x: 1595, y: 232, width: 120, height: 44),
      Rect(x: 1595, y: 148, width: 120, height: 44),
    ],
    todayDownScore: LayoutScore(
      overlaps: 0,
      crampedLabels: 0,
      crossings: 0,
      againstFlow: 0,
      smallestGap: 40,
      area: 489_700,
      length: 3317,
    ),
    todayRightScore: LayoutScore(
      overlaps: 0,
      crampedLabels: 0,
      crossings: 0,
      againstFlow: 0,
      smallestGap: 40,
      area: 538_510,
      length: 5484,
    ),
  )
}

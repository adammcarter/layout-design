import CoreGeometry

// Frozen numbers: see `GroupedSample+All.swift` for where they come from.
extension GroupedSample {
  /// Three groups one inside the next, with links between the levels.
  static let nestedDeep = GroupedSample(
    name: "nestedDeep",
    isHeldOut: true,
    sizes: [
      Size(width: 120, height: 44),
      .zero,
      Size(width: 140, height: 44),
      .zero,
      Size(width: 125, height: 44),
      .zero,
      Size(width: 132, height: 60),
      Size(width: 132, height: 44),
      Size(width: 125, height: 44),
    ],
    containers: [
      nil,
      nil,
      1,
      1,
      3,
      3,
      5,
      5,
      nil,
    ],
    links: [
      SampleLink(from: 0, to: 2, label: Size(width: 67, height: 22)),
      SampleLink(from: 2, to: 4, label: Size(width: 67, height: 22)),
      SampleLink(from: 4, to: 6, label: .zero),
      SampleLink(from: 4, to: 7, label: Size(width: 80, height: 22)),
      SampleLink(from: 6, to: 7, label: Size(width: 54, height: 22)),
      SampleLink(from: 7, to: 8, label: Size(width: 93, height: 22)),
    ],
    todayDown: [
      Rect(x: 99, y: 0, width: 120, height: 44),
      Rect(x: 0, y: 154, width: 312.67, height: 734),
      Rect(x: 88.83, y: 198, width: 140, height: 44),
      Rect(x: 24, y: 352, width: 264.67, height: 504),
      Rect(x: 96.33, y: 396, width: 125, height: 44),
      Rect(x: 48, y: 550, width: 205, height: 274),
      Rect(x: 72, y: 594, width: 132, height: 60),
      Rect(x: 94, y: 756, width: 132, height: 44),
      Rect(x: 97, y: 998, width: 125, height: 44),
    ],
    todayRight: [
      Rect(x: 0, y: 147, width: 120, height: 44),
      Rect(x: 275, y: 0, width: 1146, height: 289),
      Rect(x: 299, y: 147.33, width: 140, height: 44),
      Rect(x: 594, y: 44, width: 795, height: 221),
      Rect(x: 618, y: 147.33, width: 125, height: 44),
      Rect(x: 911, y: 88, width: 446, height: 153),
      Rect(x: 935, y: 132, width: 132, height: 60),
      Rect(x: 1201, y: 147.33, width: 132, height: 44),
      Rect(x: 1602, y: 147, width: 125, height: 44),
    ],
  )
}

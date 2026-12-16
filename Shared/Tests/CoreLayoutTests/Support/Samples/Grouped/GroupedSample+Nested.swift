import CoreGeometry

// Frozen numbers: see `GroupedSample+All.swift` for where they come from.
extension GroupedSample {
  /// A group inside a group, with links across both borders.
  static let nested = GroupedSample(
    name: "nested",
    isHeldOut: false,
    sizes: [
      Size(width: 120, height: 44),
      .zero,
      .zero,
      Size(width: 120, height: 44),
      Size(width: 125, height: 60),
      Size(width: 132, height: 44),
      Size(width: 120, height: 44),
    ],
    containers: [
      nil,
      nil,
      1,
      2,
      2,
      1,
      nil,
    ],
    links: [
      SampleLink(from: 0, to: 3, label: Size(width: 61, height: 22)),
      SampleLink(from: 3, to: 4, label: Size(width: 74, height: 22)),
      SampleLink(from: 4, to: 5, label: Size(width: 106, height: 22)),
      SampleLink(from: 4, to: 6, label: Size(width: 54, height: 22)),
      SampleLink(from: 0, to: 5, label: Size(width: 99, height: 22)),
    ],
    todayDown: [
      Rect(x: 134, y: 0, width: 120, height: 44),
      Rect(x: 36, y: 154, width: 316.67, height: 504),
      Rect(x: 72.17, y: 206, width: 188.5, height: 274),
      Rect(x: 114.17, y: 250, width: 120, height: 44),
      Rect(x: 111.67, y: 396, width: 125, height: 60),
      Rect(x: 196.67, y: 590, width: 132, height: 44),
      Rect(x: 0, y: 768, width: 120, height: 44),
    ],
    todayRight: [
      Rect(x: 0, y: 103, width: 120, height: 44),
      Rect(x: 307, y: 0, width: 829, height: 224.67),
      Rect(x: 339, y: 44, width: 447, height: 128),
      Rect(x: 363, y: 96, width: 120, height: 44),
      Rect(x: 637, y: 88, width: 125, height: 60),
      Rect(x: 980, y: 133, width: 132, height: 44),
      Rect(x: 1278, y: 86, width: 120, height: 44),
    ],
  )
}

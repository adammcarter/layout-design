import CoreGeometry

// Frozen numbers: see `GroupedSample+All.swift` for where they come from.
extension GroupedSample {
  /// Three groups with links from group to group and from a box to a group.
  static let groupToGroup = GroupedSample(
    name: "groupToGroup",
    isHeldOut: true,
    sizes: [
      .zero,
      Size(width: 120, height: 44),
      Size(width: 120, height: 44),
      .zero,
      Size(width: 120, height: 44),
      Size(width: 120, height: 60),
      Size(width: 120, height: 44),
      .zero,
      Size(width: 120, height: 44),
      Size(width: 120, height: 44),
    ],
    containers: [
      nil,
      0,
      0,
      nil,
      3,
      3,
      3,
      nil,
      7,
      7,
    ],
    links: [
      SampleLink(from: 1, to: 2, label: Size(width: 61, height: 22)),
      SampleLink(from: 0, to: 3, label: Size(width: 99, height: 22)),
      SampleLink(from: 4, to: 5, label: .zero),
      SampleLink(from: 5, to: 6, label: Size(width: 54, height: 22)),
      SampleLink(from: 3, to: 7, label: Size(width: 48, height: 22)),
      SampleLink(from: 6, to: 8, label: .zero),
      SampleLink(from: 8, to: 9, label: Size(width: 61, height: 22)),
      SampleLink(from: 2, to: 7, label: Size(width: 93, height: 22)),
    ],
    todayDown: [
      Rect(x: 84, y: 0, width: 173, height: 258),
      Rect(x: 113, y: 44, width: 120, height: 44),
      Rect(x: 113, y: 190, width: 120, height: 44),
      Rect(x: 0, y: 376, width: 168, height: 358),
      Rect(x: 24, y: 420, width: 120, height: 44),
      Rect(x: 24, y: 504, width: 120, height: 60),
      Rect(x: 24, y: 666, width: 120, height: 44),
      Rect(x: 30, y: 852, width: 173, height: 258),
      Rect(x: 59, y: 896, width: 120, height: 44),
      Rect(x: 59, y: 1042, width: 120, height: 44),
    ],
    todayRight: [
      Rect(x: 0, y: 0, width: 429, height: 118),
      Rect(x: 24, y: 44, width: 120, height: 44),
      Rect(x: 285, y: 44, width: 120, height: 44),
      Rect(x: 616, y: 32, width: 582, height: 128),
      Rect(x: 640, y: 84, width: 120, height: 44),
      Rect(x: 800, y: 76, width: 120, height: 60),
      Rect(x: 1054, y: 84, width: 120, height: 44),
      Rect(x: 1342, y: 75, width: 429, height: 118),
      Rect(x: 1366, y: 119, width: 120, height: 44),
      Rect(x: 1627, y: 119, width: 120, height: 44),
    ],
  )
}

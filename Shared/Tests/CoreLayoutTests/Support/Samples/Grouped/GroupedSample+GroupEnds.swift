import CoreGeometry

// Frozen numbers: see `GroupedSample+All.swift` for where they come from.
extension GroupedSample {
  /// Links that start or end on a group, and a group with nothing in it.
  static let groupEnds = GroupedSample(
    name: "groupEnds",
    isHeldOut: false,
    sizes: [
      Size(width: 132, height: 44),
      .zero,
      Size(width: 120, height: 44),
      Size(width: 120, height: 44),
      Size(width: 161, height: 44),
      Size(width: 120, height: 44),
    ],
    containers: [
      nil,
      nil,
      1,
      1,
      nil,
      nil,
    ],
    links: [
      SampleLink(from: 0, to: 1, label: Size(width: 42, height: 22)),
      SampleLink(from: 2, to: 3, label: Size(width: 61, height: 22)),
      SampleLink(from: 1, to: 5, label: Size(width: 48, height: 22)),
      SampleLink(from: 3, to: 4, label: Size(width: 74, height: 22)),
      SampleLink(from: 0, to: 4, label: .zero),
    ],
    todayDown: [
      Rect(x: 179, y: 0, width: 132, height: 44),
      Rect(x: 70, y: 146, width: 173, height: 258),
      Rect(x: 99, y: 190, width: 120, height: 44),
      Rect(x: 99, y: 336, width: 120, height: 44),
      Rect(x: 160, y: 514, width: 161, height: 44),
      Rect(x: 0, y: 514, width: 120, height: 44),
    ],
    todayRight: [
      Rect(x: 0, y: 102, width: 132, height: 44),
      Rect(x: 254, y: 0, width: 429, height: 118),
      Rect(x: 278, y: 44, width: 120, height: 44),
      Rect(x: 539, y: 44, width: 120, height: 44),
      Rect(x: 845, y: 108, width: 161, height: 44),
      Rect(x: 845, y: 24, width: 120, height: 44),
    ],
  )
}

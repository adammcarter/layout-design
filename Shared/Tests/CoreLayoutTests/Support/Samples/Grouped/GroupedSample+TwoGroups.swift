import CoreGeometry

// Frozen numbers: see `GroupedSample+All.swift` for where they come from.
extension GroupedSample {
  /// Two groups with links inside each, links from one to the other and one link back.
  static let twoGroups = GroupedSample(
    name: "twoGroups",
    isHeldOut: false,
    sizes: [
      .zero,
      Size(width: 120, height: 44),
      Size(width: 120, height: 60),
      Size(width: 120, height: 44),
      .zero,
      Size(width: 132, height: 44),
      Size(width: 120, height: 44),
    ],
    containers: [
      nil,
      0,
      0,
      0,
      nil,
      4,
      4,
    ],
    links: [
      SampleLink(from: 1, to: 2, label: Size(width: 74, height: 22)),
      SampleLink(from: 2, to: 3, label: .zero),
      SampleLink(from: 3, to: 5, label: Size(width: 74, height: 22)),
      SampleLink(from: 3, to: 6, label: .zero),
      SampleLink(from: 2, to: 6, label: Size(width: 61, height: 22)),
      SampleLink(from: 5, to: 1, label: Size(width: 93, height: 22)),
    ],
    todayDown: [
      Rect(x: 82, y: 0, width: 193, height: 358),
      Rect(x: 126, y: 44, width: 120, height: 44),
      Rect(x: 126, y: 190, width: 120, height: 60),
      Rect(x: 106, y: 290, width: 120, height: 44),
      Rect(x: 0, y: 476, width: 340, height: 112),
      Rect(x: 24, y: 520, width: 132, height: 44),
      Rect(x: 196, y: 520, width: 120, height: 44),
    ],
    todayRight: [
      Rect(x: 0, y: 45, width: 602, height: 137),
      Rect(x: 24, y: 99, width: 120, height: 44),
      Rect(x: 298, y: 91, width: 120, height: 60),
      Rect(x: 458, y: 89, width: 120, height: 44),
      Rect(x: 791, y: 0, width: 180, height: 196),
      Rect(x: 815, y: 44, width: 132, height: 44),
      Rect(x: 815, y: 128, width: 120, height: 44),
    ],
  )
}

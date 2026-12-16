import CoreGeometry

// Frozen numbers: see `GroupedSample+All.swift` for where they come from.
extension GroupedSample {
  /// One group of three boxes, with links into it, out of it and inside it.
  static let oneGroup = GroupedSample(
    name: "oneGroup",
    isHeldOut: false,
    sizes: [
      Size(width: 120, height: 44),
      .zero,
      Size(width: 132, height: 60),
      Size(width: 120, height: 44),
      Size(width: 132, height: 44),
      Size(width: 120, height: 44),
      Size(width: 120, height: 44),
    ],
    containers: [
      nil,
      nil,
      1,
      1,
      1,
      nil,
      nil,
    ],
    links: [
      SampleLink(from: 0, to: 2, label: Size(width: 93, height: 22)),
      SampleLink(from: 2, to: 3, label: Size(width: 93, height: 22)),
      SampleLink(from: 2, to: 4, label: Size(width: 157, height: 22)),
      SampleLink(from: 2, to: 5, label: Size(width: 93, height: 22)),
      SampleLink(from: 4, to: 6, label: .zero),
    ],
    todayDown: [
      Rect(x: 267, y: 0, width: 120, height: 44),
      Rect(x: 36, y: 154, width: 414, height: 282),
      Rect(x: 261, y: 198, width: 132, height: 60),
      Rect(x: 122, y: 368, width: 120, height: 44),
      Rect(x: 294, y: 368, width: 132, height: 44),
      Rect(x: 0, y: 568, width: 120, height: 44),
      Rect(x: 300, y: 484, width: 120, height: 44),
    ],
    todayRight: [
      Rect(x: 0, y: 138, width: 120, height: 44),
      Rect(x: 301, y: 0, width: 557, height: 227),
      Rect(x: 325, y: 130, width: 132, height: 60),
      Rect(x: 702, y: 69, width: 120, height: 44),
      Rect(x: 702, y: 153, width: 132, height: 44),
      Rect(x: 1066, y: 22, width: 120, height: 44),
      Rect(x: 906, y: 153, width: 120, height: 44),
    ],
  )
}

import CoreGeometry

// Frozen numbers: see `GroupedSample+All.swift` for where they come from.
extension GroupedSample {
  /// A group whose boxes link only to boxes outside it.
  static let outwardOnly = GroupedSample(
    name: "outwardOnly",
    isHeldOut: true,
    sizes: [
      .zero,
      Size(width: 125, height: 44),
      Size(width: 125, height: 44),
      Size(width: 140, height: 44),
      Size(width: 120, height: 60),
      Size(width: 120, height: 44),
      Size(width: 120, height: 44),
    ],
    containers: [
      nil,
      0,
      0,
      0,
      nil,
      nil,
      nil,
    ],
    links: [
      SampleLink(from: 1, to: 4, label: Size(width: 48, height: 22)),
      SampleLink(from: 2, to: 5, label: .zero),
      SampleLink(from: 3, to: 4, label: Size(width: 48, height: 22)),
      SampleLink(from: 4, to: 6, label: Size(width: 67, height: 22)),
      SampleLink(from: 2, to: 6, label: Size(width: 61, height: 22)),
      SampleLink(from: 5, to: 6, label: .zero),
    ],
    todayDown: [
      Rect(x: 0, y: 0, width: 518, height: 112),
      Rect(x: 24, y: 44, width: 125, height: 44),
      Rect(x: 189, y: 44, width: 125, height: 44),
      Rect(x: 354, y: 44, width: 140, height: 44),
      Rect(x: 47, y: 230, width: 120, height: 60),
      Rect(x: 148, y: 330, width: 120, height: 44),
      Rect(x: 148, y: 414, width: 120, height: 44),
    ],
    todayRight: [
      Rect(x: 0, y: 0, width: 188, height: 280),
      Rect(x: 39, y: 44, width: 125, height: 44),
      Rect(x: 39, y: 128, width: 125, height: 44),
      Rect(x: 24, y: 212, width: 140, height: 44),
      Rect(x: 332, y: 46, width: 120, height: 60),
      Rect(x: 492, y: 117, width: 120, height: 44),
      Rect(x: 652, y: 117, width: 120, height: 44),
    ],
  )
}

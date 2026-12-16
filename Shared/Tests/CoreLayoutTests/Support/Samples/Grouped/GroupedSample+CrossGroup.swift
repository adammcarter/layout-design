import CoreGeometry

// Frozen numbers: see `GroupedSample+All.swift` for where they come from.
extension GroupedSample {
  /// Two groups joined by several links, with boxes outside linked into both.
  static let crossGroup = GroupedSample(
    name: "crossGroup",
    isHeldOut: false,
    sizes: [
      Size(width: 120, height: 44),
      .zero,
      Size(width: 120, height: 60),
      Size(width: 120, height: 44),
      Size(width: 125, height: 44),
      .zero,
      Size(width: 120, height: 44),
      Size(width: 120, height: 60),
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
      5,
      5,
      5,
      nil,
    ],
    links: [
      SampleLink(from: 0, to: 2, label: Size(width: 67, height: 22)),
      SampleLink(from: 2, to: 3, label: .zero),
      SampleLink(from: 2, to: 4, label: Size(width: 54, height: 22)),
      SampleLink(from: 3, to: 6, label: Size(width: 67, height: 22)),
      SampleLink(from: 2, to: 7, label: Size(width: 61, height: 22)),
      SampleLink(from: 7, to: 8, label: Size(width: 48, height: 22)),
      SampleLink(from: 6, to: 9, label: .zero),
      SampleLink(from: 8, to: 9, label: Size(width: 61, height: 22)),
      SampleLink(from: 0, to: 6, label: Size(width: 61, height: 22)),
    ],
    todayDown: [
      Rect(x: 316, y: 0, width: 120, height: 44),
      Rect(x: 60, y: 154, width: 295.5, height: 304),
      Rect(x: 179, y: 198, width: 120, height: 60),
      Rect(x: 109, y: 306, width: 120, height: 44),
      Rect(x: 206.5, y: 390, width: 125, height: 44),
      Rect(x: 0, y: 576, width: 328, height: 274),
      Rect(x: 184, y: 625.33, width: 120, height: 44),
      Rect(x: 24, y: 620, width: 120, height: 60),
      Rect(x: 24, y: 782, width: 120, height: 44),
      Rect(x: 44, y: 960, width: 120, height: 44),
    ],
    todayRight: [
      Rect(x: 0, y: 235, width: 120, height: 44),
      Rect(x: 275, y: 30, width: 501, height: 205),
      Rect(x: 299, y: 138, width: 120, height: 60),
      Rect(x: 467, y: 99, width: 120, height: 44),
      Rect(x: 627, y: 161, width: 125, height: 44),
      Rect(x: 939, y: 0, width: 416, height: 212),
      Rect(x: 963, y: 144, width: 120, height: 44),
      Rect(x: 963, y: 44, width: 120, height: 60),
      Rect(x: 1211, y: 52, width: 120, height: 44),
      Rect(x: 1504, y: 59, width: 120, height: 44),
    ],
  )
}

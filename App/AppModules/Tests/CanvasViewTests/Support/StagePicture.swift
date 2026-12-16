import AppKit

/// What a view drew, as RGBA pixels in rows from the top.
struct StagePicture: Equatable {
  let width: Int
  let height: Int
  let bytesPerRow: Int
  let bytes: [UInt8]

  /// The four bytes of the pixel at the column and row.
  func pixel(
    x: Int,
    y: Int,
  ) -> [UInt8] {
    let start = y * bytesPerRow + x * 4
    return Array(bytes[start ..< start + 4])
  }

  /// The pixels whose middles lie inside the rectangle, given in pixels.
  func pixels(in rect: CGRect) -> [[UInt8]] {
    let columns = max(Int(rect.minX.rounded(.up)), 0) ..< min(Int(rect.maxX.rounded(.down)), width)
    let rows = max(Int(rect.minY.rounded(.up)), 0) ..< min(Int(rect.maxY.rounded(.down)), height)
    return rows.flatMap { y in
      columns.map { x in
        pixel(x: x, y: y)
      }
    }
  }

  /// How many pixels differ from the other picture's, outside every one of the rectangles,
  /// given in pixels.
  func differences(
    from other: StagePicture,
    outside rects: [CGRect],
  ) -> Int {
    var count = 0
    for y in 0 ..< height {
      for x in 0 ..< width where pixel(x: x, y: y) != other.pixel(x: x, y: y) {
        let middle = CGPoint(x: Double(x) + 0.5, y: Double(y) + 0.5)
        let isInside = rects.contains { rect in
          rect.contains(middle)
        }
        if !isInside {
          count += 1
        }
      }
    }
    return count
  }
}

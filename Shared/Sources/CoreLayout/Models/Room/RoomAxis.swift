import CoreGeometry

/// The places a rectangle is tried at along one axis, in order, with where its inside, or the
/// band round it that counts as near, starts and ends at each: what it could lie over or come
/// near along that axis is found by halving.
struct RoomAxis {
  let starts: [Double]

  /// Where the rectangle's inside starts and ends at each place; both only grow.
  private let insideStarts: [Double]
  private let insideEnds: [Double]

  /// Places across, for a rectangle of the given width.
  init(
    lefts: [Double],
    width: Double,
    reach: RoomReach = .inside,
  ) {
    let insides = lefts.map { left in
      reach.box(of: Rect(x: left, y: 0, width: width, height: 0))
    }

    starts = lefts
    insideStarts = insides.map(\.minX)
    insideEnds = insides.map(\.maxX)
  }

  /// Places down, for a rectangle of the given height.
  init(
    tops: [Double],
    height: Double,
    reach: RoomReach = .inside,
  ) {
    let insides = tops.map { top in
      reach.box(of: Rect(x: 0, y: top, width: 0, height: height))
    }

    starts = tops
    insideStarts = insides.map(\.minY)
    insideEnds = insides.map(\.maxY)
  }

  var count: Int {
    starts.count
  }

  /// Where the rectangle's inside starts at a place.
  func insideStart(at place: Int) -> Double {
    insideStarts[place]
  }

  /// Where the rectangle's inside ends at a place.
  func insideEnd(at place: Int) -> Double {
    insideEnds[place]
  }

  /// The rectangle's inside at a place across, between the heights of the row given.
  func inside(
    at place: Int,
    across row: RoomBox,
  ) -> RoomBox {
    RoomBox(
      minX: insideStarts[place],
      minY: row.minY,
      maxX: insideEnds[place],
      maxY: row.maxY,
      hasArea: row.hasArea,
    )
  }

  /// The places at which the rectangle's inside overlaps the stretch of the axis between
  /// the two values, touching aside.
  func span(
    from low: Double,
    to high: Double,
  ) -> Range<Int> {
    var first = 0
    var last = insideEnds.count
    while first < last {
      let middle = (first + last) / 2
      if insideEnds[middle] > low {
        last = middle
      } else {
        first = middle + 1
      }
    }

    let start = first
    last = insideStarts.count
    while first < last {
      let middle = (first + last) / 2
      if insideStarts[middle] >= high {
        last = middle
      } else {
        first = middle + 1
      }
    }

    return start ..< first
  }
}

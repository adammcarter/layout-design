import CoreGeometry

/// The places a rectangle is tried at across and down, with how far it reaches at each.
struct RoomAxes {
  let columns: RoomAxis
  let rows: RoomAxis

  init(
    lefts: [Double],
    tops: [Double],
    size: Size,
    reach: RoomReach,
  ) {
    columns = RoomAxis(lefts: lefts, width: size.width, reach: reach)
    rows = RoomAxis(tops: tops, height: size.height, reach: reach)
  }

  /// The block of cells at which the rectangle's reach overlaps the box, touching aside.
  func piece(of box: RoomBox) -> RoomPiece {
    RoomPiece(
      rows: rows.span(from: box.minY, to: box.maxY),
      columns: columns.span(from: box.minX, to: box.maxX),
    )
  }
}

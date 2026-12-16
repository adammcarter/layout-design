import CoreGraphics

/// How far the room may travel over the drawing along one axis: until only a strip of the
/// drawing is left in the room. Every length is in the drawing's units, at one zoom.
struct RoamAxis {
  /// How much of the drawing stays in the room at the furthest pan, in points on screen.
  static let strip: CGFloat = 120

  /// The least place the room's start may go: the room's end leaves the kept length past the
  /// drawing's start.
  let least: CGFloat

  /// The greatest place the room's start may go: it leaves the kept length before the
  /// drawing's end.
  let greatest: CGFloat

  /// How far the room may go past each of the drawing's edges: the room less the kept length.
  let reach: CGFloat

  /// The limits for a drawing from `start` and `length` long, in a room `room` long, at a
  /// zoom of `scale` drawing units to a point on screen. The kept length is the strip, or
  /// the whole drawing when that is shorter, or the whole room when that is shorter still,
  /// so both of the drawing's edges can always be reached. A room or a drawing below no size
  /// counts as no size.
  init(
    start: CGFloat,
    length: CGFloat,
    room: CGFloat,
    scale: CGFloat,
  ) {
    let length = max(length, 0)
    let room = max(room, 0)
    let kept = min(Self.strip * scale, length, room)

    least = start + kept - room
    greatest = start + length - kept
    reach = room - kept
  }

  /// The given start of the room, held within the limits.
  func clamped(_ roomStart: CGFloat) -> CGFloat {
    min(max(roomStart, least), greatest)
  }
}

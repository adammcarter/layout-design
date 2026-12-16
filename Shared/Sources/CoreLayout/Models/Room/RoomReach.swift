import CoreGeometry

/// How near a rectangle something must come to count, each worked out as the judge of notes
/// works it out: into its inside, or near enough to crowd it.
enum RoomReach {
  /// The rectangle with the give taken off: a thing meeting this lies under it.
  case inside

  /// The rectangle grown by the breathing room less the give: a wall or card meeting this
  /// crowds it.
  case near

  /// The rectangle grown by the breathing room, then with the give taken off: a line, pin or
  /// border running through this crowds it.
  case around

  /// The box a thing must meet, for a rectangle.
  func box(of rect: Rect) -> RoomBox {
    let room = RoomMetrics.breathingRoom
    switch self {
    case .inside:
      return RoomBox.inside(of: rect)
    case .near:
      let reach = room - RoomMetrics.give
      return RoomBox(rect.insetBy(horizontal: -reach, vertical: -reach))
    case .around:
      return RoomBox.inside(of: rect.insetBy(horizontal: -room, vertical: -room))
    }
  }
}

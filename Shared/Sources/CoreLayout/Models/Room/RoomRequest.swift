import CoreGeometry

/// A rectangle that needs room beside an anchor.
public struct RoomRequest: Equatable, Hashable, Sendable {
  /// The rectangle's size.
  public var size: Size

  /// What the rectangle sits beside and is pinned to: a straight pin runs from the rectangle
  /// to it.
  public var anchor: Rect

  /// Which stack the request belongs to: requests with the same stack sit beside one
  /// anchor, stacked above it at the spot they have today, and each pin takes the lane of its
  /// request's place among them.
  public var stack: Int

  /// The spot the rectangle would like and the room it keeps; none for the spot it has today
  /// in its stack above the anchor, with 8 of room.
  public var preference: RoomPreference?

  /// Creates a value from every one of its fields.
  public init(
    size: Size,
    anchor: Rect,
    stack: Int,
    preference: RoomPreference? = nil,
  ) {
    self.size = size
    self.anchor = anchor
    self.stack = stack
    self.preference = preference
  }
}

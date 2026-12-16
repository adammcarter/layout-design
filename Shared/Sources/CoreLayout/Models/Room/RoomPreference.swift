import CoreGeometry

/// The spot a rectangle would like beside its anchor, in place of the spot it has today
/// above it, and the room it keeps.
public struct RoomPreference: Equatable, Hashable, Sendable {
  /// The origin the rectangle would like. It is taken when it is beside the anchor, covers no
  /// wall and comes no nearer than the clearance to any wall; else the search takes the spot
  /// beside the anchor that costs least, nearest this one.
  public var origin: Point

  /// The least gap the rectangle keeps to its anchor and to every wall, where it can. Below
  /// the search's own 8 it is 8.
  public var clearance: Double

  /// Creates a value from every one of its fields.
  public init(
    origin: Point,
    clearance: Double,
  ) {
    self.origin = origin
    self.clearance = clearance
  }
}

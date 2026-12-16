import CoreGeometry

/// Where a set of boxes sit: a frame for each, in the order the boxes were given.
public struct Arrangement: Equatable, Hashable, Sendable {
  /// Each box's frame, in the order the boxes were given.
  public var frames: [Rect]

  /// Creates a value from every one of its fields.
  public init(frames: [Rect]) {
    self.frames = frames
  }
}

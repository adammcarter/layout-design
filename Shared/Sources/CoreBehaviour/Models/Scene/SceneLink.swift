import CoreDiagram
import CoreGeometry

/// An arrow being drawn from the dot of a shape: a line from the dot's centre to the pointer,
/// and the shape it would join if let go now.
public struct SceneLink: Equatable, Hashable, Sendable {
  /// The dot's centre, in the scene's units.
  public var start: Point

  /// The pointer, in the scene's units.
  public var end: Point

  /// The shape under the pointer the arrow would end at; none when there is no shape there
  /// but the one it starts at.
  public var target: ItemIdentifier?

  /// Creates a value from every one of its fields.
  public init(
    start: Point,
    end: Point,
    target: ItemIdentifier?,
  ) {
    self.start = start
    self.end = end
    self.target = target
  }
}

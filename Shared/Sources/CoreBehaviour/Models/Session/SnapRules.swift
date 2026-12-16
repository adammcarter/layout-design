/// What a drag of shapes and figures clicks into: the edges and middles of the shapes it may line
/// up with, the grid, both or neither. Where a line of a shape is within reach on an axis, that
/// line wins on that axis; otherwise the axis lands on the grid, if there is one.
public struct SnapRules: Equatable, Sendable {
  /// Whether the moving frame clicks into line with the edges and middles of other shapes, with
  /// a guide for each line it is in.
  public var snapsToBoxes: Bool

  /// The grid whose steps the moving frame's top-left corner lands on, whatever the zoom; none
  /// for no grid.
  public var grid: CanvasGrid?

  /// Rules that click into line with other shapes or not, and onto the grid if one is given.
  public init(
    snapsToBoxes: Bool,
    grid: CanvasGrid?,
  ) {
    self.snapsToBoxes = snapsToBoxes
    self.grid = grid
  }
}

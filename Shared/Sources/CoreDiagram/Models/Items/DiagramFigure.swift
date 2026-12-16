import CoreGeometry

/// A picture in a diagram, drawn whole from its source text in a notation CoreDiagram never
/// interprets.
///
/// A figure stands alone: no connector starts or ends on it, no note is pinned to it, it sits
/// in no frame and holds nothing.
public struct DiagramFigure: Equatable, Hashable, Sendable {
  /// The figure's identifier.
  public var id: ItemIdentifier

  /// The figure's title; empty means none.
  public var title: String

  /// The name of the notation the source is written in; stored, never interpreted.
  public var notation: FigureNotation

  /// The text the picture is drawn from; never blank.
  public var source: String

  /// Where the figure sits; none means it waits for auto-layout.
  public var position: DiagramPosition?

  /// The size the picture is drawn at.
  public var size: Size

  /// Creates a value from every one of its fields.
  public init(
    id: ItemIdentifier,
    title: String,
    notation: FigureNotation,
    source: String,
    position: DiagramPosition?,
    size: Size,
  ) {
    self.id = id
    self.title = title
    self.notation = notation
    self.source = source
    self.position = position
    self.size = size
  }
}

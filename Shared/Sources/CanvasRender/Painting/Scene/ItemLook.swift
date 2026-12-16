/// How the painter paints one item of a scene: how opaque, from 0 (not painted at all) to 1,
/// how large about the item's own centre, where 1 is its own size, and for a connector how much
/// of its route is drawn, from its start, where 1 is all of it, and how opaque its label and badge
/// are against the rest of it. A connector's centre is the middle of the box round its line. An
/// item with no look, or one fully opaque at its own size, drawn whole with its label in full, is
/// painted exactly as it is without one.
public struct ItemLook: Equatable, Sendable {
  public var opacity: Double
  public var scale: Double

  /// The part of a connector's route drawn, by length from its start: 1 draws it whole with its
  /// heads; less draws its line cut there, its end head riding the tip of the cut, pointing along
  /// the route there, and none of it at 0. Other items ignore it.
  public var drawn: Double

  /// How opaque a connector's label and badge are, as a share of `opacity`, from 0, not painted,
  /// to 1, as opaque as the line. Other items ignore it.
  public var labelOpacity: Double

  /// A look of the opacity and scale, drawn whole with its label in full unless told otherwise.
  public init(
    opacity: Double,
    scale: Double,
    drawn: Double = 1,
    labelOpacity: Double = 1,
  ) {
    self.opacity = opacity
    self.scale = scale
    self.drawn = drawn
    self.labelOpacity = labelOpacity
  }
}

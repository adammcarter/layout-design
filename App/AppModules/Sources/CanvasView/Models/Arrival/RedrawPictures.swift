import CoreGraphics

/// The two pictures a redraw fades between, made once when it starts to play: the scene before
/// and the scene after, each of the same part of the canvas, in the scene's own points, at the
/// pixels the screen shows that part at. Let go of when the redraw ends.
final class RedrawPictures {
  /// The scene before, painted live across the part.
  let before: CGImage

  /// The scene after, painted live across the part.
  let after: CGImage

  /// The part of the canvas both show, in the scene's own points.
  let area: CGRect

  init(
    before: CGImage,
    after: CGImage,
    area: CGRect,
  ) {
    self.before = before
    self.after = after
    self.area = area
  }
}

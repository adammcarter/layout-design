import CoreGraphics

/// A glide at one zoom from one place to another: the corner of the drawing the canvas shows
/// from moves along the straight line between them, an equal stretch over every equal part of
/// the way.
struct PlaceGlide {
  /// How far apart, in points on screen, two places are when a move between them would show
  /// nothing: half a point.
  private static let leastMove: CGFloat = 0.5

  /// The zoom the canvas keeps all the way.
  let zoom: CGFloat

  /// The corner of the drawing the canvas shows from as the glide begins.
  let start: CGPoint

  /// The corner of the drawing the canvas shows from as the glide ends.
  let end: CGPoint

  /// A move at the zoom from showing the drawing from `start` to showing it from `end`.
  /// None when the two places are as good as the same.
  init?(
    at zoom: CGFloat,
    showingFrom start: CGPoint,
    to end: CGPoint,
  ) {
    let travel = max(abs(end.x - start.x), abs(end.y - start.y)) * zoom
    guard travel >= Self.leastMove else {
      return nil
    }

    self.zoom = zoom
    self.start = start
    self.end = end
  }

  /// The corner of the drawing the canvas shows from part of the way along, from 0 at the
  /// start to 1 at the end, exactly on each at its end.
  func origin(at progress: CGFloat) -> CGPoint {
    if progress <= 0 {
      return start
    }
    if progress >= 1 {
      return end
    }

    return CGPoint(
      x: start.x + (end.x - start.x) * progress,
      y: start.y + (end.y - start.y) * progress,
    )
  }
}

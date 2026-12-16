import CoreGraphics

/// A glide from one zoom to another about a point of the drawing. That point stays where it
/// is in the window all the way, and everything else grows or shrinks around it.
struct ZoomGlide {
  /// How close two zooms are when a glide between them would show nothing: a thousandth.
  private static let leastChange: CGFloat = 0.001

  let from: CGFloat
  let to: CGFloat

  /// The corner of the drawing the canvas shows from as the glide begins.
  let start: CGPoint

  /// The point of the drawing that stays where it is in the window.
  let anchor: CGPoint

  /// A glide between two zooms that holds a point of the drawing where it is in the window,
  /// beginning with the canvas showing the drawing from `start`. None when the two zooms are
  /// as good as the same.
  init?(
    from: CGFloat,
    showingFrom start: CGPoint,
    to: CGFloat,
    holding anchor: CGPoint,
  ) {
    guard abs(to / from - 1) >= Self.leastChange else {
      return nil
    }

    self.from = from
    self.to = to
    self.start = start
    self.anchor = anchor
  }

  /// A glide from one view of the drawing exactly to another: from showing it from `start`
  /// at the zoom `from`, to showing it from `end` at the zoom `to`. It holds the one point
  /// that sits at the same place in the window in both views. None when the two zooms are as
  /// good as the same.
  init?(
    from: CGFloat,
    showingFrom start: CGPoint,
    to: CGFloat,
    showingFrom end: CGPoint,
  ) {
    let shared = CGPoint(
      x: (start.x * from - end.x * to) / (from - to),
      y: (start.y * from - end.y * to) / (from - to),
    )
    self.init(from: from, showingFrom: start, to: to, holding: shared)
  }

  /// The zoom part of the way along, from 0 at the start to 1 at the end. The zoom changes
  /// by the same proportion over every equal part, so a long glide keeps an even pace instead
  /// of rushing at one end.
  func amount(at progress: CGFloat) -> CGFloat {
    if progress <= 0 {
      return from
    }
    if progress >= 1 {
      return to
    }

    return from * pow(to / from, progress)
  }

  /// The corner of the drawing the canvas shows from at a zoom along the way. It is worked
  /// out from where the glide began, never from the frame before: the canvas rounds each
  /// frame to whole pixels, and frame upon frame that rounding would add up and walk the
  /// drawing off its point.
  func origin(at amount: CGFloat) -> CGPoint {
    CGPoint(
      x: anchor.x - (anchor.x - start.x) * from / amount,
      y: anchor.y - (anchor.y - start.y) * from / amount,
    )
  }
}

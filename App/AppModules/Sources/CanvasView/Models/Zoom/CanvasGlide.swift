import CoreGraphics

/// A glide the canvas plays: a change of zoom about a fixed point, or a move at one zoom when
/// only the place changes.
enum CanvasGlide {
  case zoom(ZoomGlide)
  case place(PlaceGlide)

  /// A glide from one view of the drawing to another: a change of zoom when the two zooms
  /// differ, else a move when the two places do. None when the two views are as good as the
  /// same.
  init?(
    from: CGFloat,
    showingFrom start: CGPoint,
    to: CGFloat,
    showingFrom end: CGPoint,
  ) {
    if let zoom = ZoomGlide(from: from, showingFrom: start, to: to, showingFrom: end) {
      self = .zoom(zoom)
    } else if let place = PlaceGlide(at: to, showingFrom: start, to: end) {
      self = .place(place)
    } else {
      return nil
    }
  }

  /// The zoom the glide ends at.
  var to: CGFloat {
    switch self {
    case let .zoom(glide): glide.to
    case let .place(glide): glide.zoom
    }
  }

  /// The zoom, and the corner of the drawing the canvas shows from, part of the way along,
  /// from 0 to 1.
  func view(at progress: CGFloat) -> (zoom: CGFloat, origin: CGPoint) {
    switch self {
    case let .zoom(glide):
      let amount = glide.amount(at: progress)
      return (amount, glide.origin(at: amount))
    case let .place(glide):
      return (glide.zoom, glide.origin(at: progress))
    }
  }
}

import CoreGraphics

/// Where the canvas showed the drawing from, and where the drawing's area began in the scene,
/// at one moment. A scene shown from the same scene point leaves everything on it where it was
/// on screen.
struct CanvasHold {
  /// The clip view's bounds origin, in the drawing's units.
  let shownFrom: CGPoint

  /// The top-left corner of the drawing's area, in the scene's units.
  let areaOrigin: CGPoint
}

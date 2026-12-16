import AppKit
import CanvasRender
import CoreBehaviour
import CoreDiagram

/// A change too large to play in its beats is redrawn (`CanvasMotion.isRedraw`): held, the
/// canvas paints the scene before live over the scene after; once it plays, it makes two
/// pictures, once, of the part of the canvas the window shows, with a margin, at the pixels the
/// screen shows it at, one of the scene before and one of the scene after, and fades between
/// them (`RedrawView`). A scroll, a zoom, a resize, or a change of the screen's pixels or of the
/// appearance under them ends it at once on the scene after. Its pictures go when it ends.
extension CanvasScrollView {
  /// How far past what the window shows the redraw's pictures reach, in points of the drawing.
  static let redrawMargin: CGFloat = 32

  /// The most pixels either of a redraw's pictures may have: 24 million, 96 MB each, room for a
  /// full-screen window on a 6K display at 2x with the margin. A redraw whose pictures would
  /// have more shows the scene after at once.
  static let redrawPixelBudget = 24_000_000

  /// Holds a redraw at its start: the scene before painted live over the scene after.
  func holdRedraw(
    from before: DiagramScene,
    pictures: [ItemIdentifier: FigurePicture],
  ) {
    drawing.redraw.shownChanged = { [weak self] in
      self?.endRedrawShownMoved(force: true)
    }
    drawing.redraw.hold(before, pictures: pictures, over: drawing.scene)
  }

  /// Makes the held redraw's two pictures, once, as it starts to play; false when there is no
  /// window or either cannot be made.
  func startRedraw() -> Bool {
    guard let before = drawing.redraw.before, let window else {
      return false
    }

    let scale = Double(window.backingScaleFactor * magnification)
    let shown = onScreenPixels(
      drawing.convert(contentView.bounds, from: contentView)
        .insetBy(dx: -Self.redrawMargin, dy: -Self.redrawMargin),
      scale: scale,
    )
    let pixels = (shown.width * scale).rounded() * (shown.height * scale).rounded()
    guard pixels <= Double(Self.redrawPixelBudget) else {
      return false
    }

    let origin = CanvasArea.rect(around: drawing.scene).origin
    let area = shown.offsetBy(dx: origin.x, dy: origin.y)
    let painter = drawing.livePainter(for: [before, drawing.scene])
    let maker = redrawPictureMaker
    guard
      let old = maker.picture(
        of: before,
        in: area,
        scale: scale,
        painter: painter,
        pictures: drawing.redraw.beforePictures,
      ),
      let new = maker.picture(
        of: drawing.scene,
        in: area,
        scale: scale,
        painter: painter,
        pictures: drawing.pictures,
      )
    else {
      return false
    }

    drawing.redraw.play(RedrawPictures(before: old, after: new, area: area))
    redrawShown = contentView.bounds
    return true
  }

  /// The rectangle of the drawing grown out to the screen's pixel grid at the scale, its pixels
  /// per point of the drawing: the clip view's corner sits on a pixel, so each edge is moved out
  /// to a whole number of pixels from it. A picture of it, as many pixels as it covers, is drawn
  /// one pixel to one pixel, each landing where live painting puts it.
  func onScreenPixels(
    _ rect: CGRect,
    scale: Double,
  ) -> CGRect {
    let corner = drawing.convert(contentView.bounds.origin, from: contentView)
    let snap = { (point: Double, start: Double, rule: FloatingPointRoundingRule) -> Double in
      start + ((point - start) * scale).rounded(rule) / scale
    }
    let minX = snap(rect.minX, corner.x, .down)
    let minY = snap(rect.minY, corner.y, .down)
    return CGRect(
      x: minX,
      y: minY,
      width: snap(rect.maxX, corner.x, .up) - minX,
      height: snap(rect.maxY, corner.y, .up) - minY,
    )
  }

  /// A redraw playing ends at once, on the scene after, when what the window shows has moved
  /// from where its pictures were made, or whenever told to.
  func endRedrawShownMoved(force: Bool = false) {
    guard let shown = redrawShown, force || contentView.bounds != shown else {
      return
    }

    motionEnded()
  }

  /// Lets go of the redraw and its pictures.
  func letGoOfRedraw() {
    redrawShown = nil
    drawing.redraw.letGo()
  }
}

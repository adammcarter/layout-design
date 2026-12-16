import AppKit
import CanvasRender
import CoreGeometry

/// Zoom to Fit and Zoom to Selection take one path: show an area of the drawing as large as
/// fits in the room, gliding there when a glide can be seen.
extension CanvasScrollView {
  /// Shows a rectangle of the scene, in the scene's units, with the margin a whole drawing has
  /// round it: as large as fits, within the zoom limits, its middle in the middle of the room
  /// as far as the limits allow. It is the person's own doing, as a pinch is, so the drawing
  /// stops following the window.
  func show(_ area: Rect) {
    following = .person
    hold = nil
    let shown = CanvasArea.viewRect(of: area, in: scene)
      .insetBy(dx: -CanvasArea.margin, dy: -CanvasArea.margin)
    glide(toShow: shown, upTo: maxMagnification, centring: true)
  }

  /// Glides to show an area of the drawing as large as fits in the room clear of the floating
  /// bars (`clearRoom`), up to `largest`:
  /// Zoom to Fit's path, for the whole drawing or a part of it. The area goes in the middle of
  /// the room, or, unless `centring`, from its start on an axis where it is bigger than the
  /// room. Without a glide it goes there at once.
  func glide(
    toShow area: CGRect,
    upTo largest: CGFloat,
    centring: Bool,
  ) {
    let room = clearRoom
    guard room.width > 0, room.height > 0 else {
      return
    }

    let target = Self.fittingMagnification(of: area.size, in: room, upTo: largest)
    glide(
      toZoom: target,
      showingFrom: origin(showing: area, at: target, centring: centring, within: room),
    )
  }

  /// Glides to the zoom, showing the drawing from the given corner, or goes there at once when
  /// there is no glide to see, or the two views are as good as the same.
  func glide(
    toZoom target: CGFloat,
    showingFrom end: CGPoint,
  ) {
    let glide = CanvasGlide(
      from: magnification,
      showingFrom: contentView.bounds.origin,
      to: target,
      showingFrom: end,
    )
    guard glides, let glide else {
      stopGliding()
      place(at: target, from: end)
      return
    }

    start(glide)
  }

  /// Where the canvas shows the drawing from to show an area of it at the given zoom, as far
  /// as the limits allow: with the area in the middle of the given part of the room, from its
  /// top-left, or, unless `centring`, from the area's start on an axis where it is bigger.
  func origin(
    showing area: CGRect,
    at magnification: CGFloat,
    centring: Bool,
    within room: CGSize,
  ) -> CGPoint {
    let shown = CGRect(
      x: Self.roomStart(
        over: area.minX,
        area.width,
        room: room.width,
        at: magnification,
        centring: centring,
      ) - contentInsets.left / magnification,
      y: Self.roomStart(
        over: area.minY,
        area.height,
        room: room.height,
        at: magnification,
        centring: centring,
      ) - contentInsets.top / magnification,
      width: contentView.frame.width / magnification,
      height: contentView.frame.height / magnification,
    )
    return contentView.constrainBoundsRect(shown).origin
  }

  /// Zooms to the given amount and shows the drawing from the given corner.
  func place(
    at amount: CGFloat,
    from origin: CGPoint,
  ) {
    hold = nil
    magnification = amount
    contentView.scroll(to: origin)
    reflectScrolledClipView(contentView)
  }

  /// Where the room starts along one axis to show a stretch of the drawing that starts at
  /// `start` and is `length` long: with the stretch in the middle of the room, or, unless
  /// `centring`, at its start when it is no smaller than the room. In the drawing's units; the
  /// room is in points on screen.
  private static func roomStart(
    over start: CGFloat,
    _ length: CGFloat,
    room: CGFloat,
    at magnification: CGFloat,
    centring: Bool,
  ) -> CGFloat {
    guard centring || length * magnification < room else {
      return start
    }

    return start + length / 2 - room / 2 / magnification
  }
}

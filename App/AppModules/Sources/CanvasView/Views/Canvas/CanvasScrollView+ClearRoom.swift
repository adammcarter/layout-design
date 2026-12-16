import AppKit

extension CanvasScrollView {
  /// The zoom that shows a whole area of the drawing in the room: as large as fits, up to
  /// `largest` (actual size unless told otherwise), else as much smaller as it takes, down to
  /// the smallest zoom.
  static func fittingMagnification(
    of drawing: CGSize,
    in room: CGSize,
    upTo largest: CGFloat = 1,
  ) -> CGFloat {
    guard drawing.width > 0, drawing.height > 0 else {
      return 1
    }

    let whole = min(room.width / drawing.width, room.height / drawing.height)
    return min(max(whole, zoomRange.lowerBound), largest)
  }

  /// The room less the strip the floating bars cover, never less than half of it: where Zoom to
  /// Fit, Zoom to Selection and a reveal show what they show.
  var clearRoom: CGSize {
    let room = room
    return CGSize(
      width: room.width,
      height: room.height - min(max(coveredBottom, 0), room.height / 2),
    )
  }

  /// Zooms and scrolls so the whole drawing shows, in the middle of the room clear of the
  /// floating bars.
  func fit() {
    let clear = clearRoom
    place(at: Self.fittingMagnification(of: drawing.frame.size, in: clear), within: clear)
  }

  /// Zooms to the given amount and shows the drawing from its top-left corner, in the middle
  /// of the given part of the room on an axis where it fits.
  func place(
    at amount: CGFloat,
    within room: CGSize,
  ) {
    guard room.width > 0, room.height > 0 else {
      return
    }

    place(
      at: amount,
      from: origin(showing: drawing.frame, at: amount, centring: false, within: room),
    )
  }
}

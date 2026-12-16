import AppKit

/// A clip view that lets the room travel over the drawing in every direction until only a
/// strip of it is left in the room (`RoamAxis`), at every zoom, whether or not the drawing
/// fits. The room is what the scroll view's content insets and its scroll bars leave. For a
/// flipped document, whose top is its smallest y.
final class RoamingClipView: NSClipView {
  /// The rectangle AppKit's own scrolling (two fingers, a wheel) travels over: the drawing,
  /// widened on every side by as far as the room may go past it. AppKit takes the range of a
  /// swipe from this and not from `constrainBoundsRect`, so the two must give the same
  /// limits exactly: measured with real swipes in the test host, a range wider than the
  /// limits let a swipe run past them on the way, from run to run.
  /// It is worked out from the drawing's own frame: AppKit's is never smaller than the clip
  /// view, which would stop a drawing shorter than the strip short of its limit. It is never
  /// narrower than the drawing, so never null.
  override var documentRect: NSRect {
    guard let drawing = documentView?.frame,
          let axes = roamAxes(showing: bounds),
          let window = enclosingScrollView?.contentInsets,
          let room = roomInsets
    else {
      return super.documentRect
    }

    // AppKit ends its range short of the window's bars only, so a scroll bar laid over the clip
    // view is added to the far end on its axis.
    let scale = bounds.width / frame.width
    var range = drawing.insetBy(dx: -axes.across.reach, dy: -axes.down.reach)
    range.size.width += (room.right - window.right) * scale
    range.size.height += (room.bottom - window.bottom) * scale
    return range
  }

  override func constrainBoundsRect(_ proposedBounds: NSRect) -> NSRect {
    var constrained = super.constrainBoundsRect(proposedBounds)
    guard let axes = roamAxes(showing: constrained),
          let insets = roomInsets
    else {
      return constrained
    }

    // The proposed origin, not AppKit's: AppKit holds it within the range at the zoom of the
    // moment, which is not always the zoom of the bounds being asked about.
    let scale = constrained.width / frame.width
    let leading = insets.left * scale
    let top = insets.top * scale
    constrained.origin.x = axes.across.clamped(proposedBounds.minX + leading) - leading
    constrained.origin.y = axes.down.clamped(proposedBounds.minY + top) - top
    return constrained
  }

  /// What the window's bars and the scroll bars cover of the clip view, in the frame's points:
  /// the scroll view's insets, and an always-shown scroll bar that AppKit lays over the clip
  /// view instead of shrinking it (as it does with a bar on both axes and a content inset).
  /// A bar beside the clip view, or an overlay bar, takes nothing from it. The clip view's own
  /// insets will not do: they are already over the zoom, the zoom of the moment, which is not
  /// always the zoom of the bounds being asked about.
  private var roomInsets: NSEdgeInsets? {
    guard let scrollView = enclosingScrollView else {
      return nil
    }

    var insets = scrollView.contentInsets
    guard scrollView.scrollerStyle == .legacy else {
      return insets
    }

    if scrollView.hasVerticalScroller,
       let bar = scrollView.verticalScroller,
       !bar.isHidden,
       bar.frame.intersects(frame)
    {
      insets.right = max(insets.right, frame.maxX - bar.frame.minX)
    }
    if scrollView.hasHorizontalScroller,
       let bar = scrollView.horizontalScroller,
       !bar.isHidden,
       bar.frame.intersects(frame)
    {
      insets.bottom = max(insets.bottom, frame.maxY - bar.frame.minY)
    }
    return insets
  }

  /// The limits on each axis for bounds of the given size. The insets are in the frame's
  /// points; the bounds are those points over the zoom.
  private func roamAxes(showing shown: NSRect) -> (across: RoamAxis, down: RoamAxis)? {
    guard let drawing = documentView?.frame,
          let insets = roomInsets,
          frame.width > 0
    else {
      return nil
    }

    let scale = shown.width / frame.width
    let across = RoamAxis(
      start: drawing.minX,
      length: drawing.width,
      room: shown.width - (insets.left + insets.right) * scale,
      scale: scale,
    )
    let down = RoamAxis(
      start: drawing.minY,
      length: drawing.height,
      room: shown.height - (insets.top + insets.bottom) * scale,
      scale: scale,
    )
    return (across, down)
  }
}

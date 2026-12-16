import AppKit
@testable import CanvasView

/// The furthest the canvas may show the drawing from on each axis, as the clip view's bounds
/// origin, worked out here from the rule's own words and apart from the canvas's sums. The
/// room is what the clip view has (an always-shown scroll bar takes its share of the view)
/// less what the window's bars cover. It may travel over the drawing (its frame, margin
/// included) until only a strip of it is left in the room: 120 points on screen, so 120 over
/// the zoom in the drawing's own units. A drawing shorter than the strip keeps all of itself in
/// view.
struct RoamLimits: CustomStringConvertible {
  /// Which end of an axis's limits.
  enum End {
    /// The least origin: the room has gone up or left until only the drawing's top or left
    /// strip is left at the room's bottom or right.
    case least
    /// The greatest origin: the room has gone down or right until only the drawing's bottom
    /// or right strip is left at the room's top or left.
    case greatest
  }

  /// How much of the drawing stays in the room at the furthest pan, in points on screen.
  static let strip: CGFloat = 120

  let across: ClosedRange<CGFloat>
  let down: ClosedRange<CGFloat>
  let zoom: CGFloat

  var description: String {
    "across \(across.lowerBound)...\(across.upperBound), "
      + "down \(down.lowerBound)...\(down.upperBound) at \(zoom)"
  }

  /// The limits of the canvas as it is, or as they would be at another zoom. Nil when the
  /// room is shorter than what must stay in it, where the rule names no limit.
  @MainActor
  init?(
    of view: CanvasScrollView,
    at zoom: CGFloat? = nil,
  ) {
    let zoom = zoom ?? view.magnification
    let drawing = view.drawing.frame
    let clip = view.contentView.frame
    let room = view.roomOnScreen
    guard let across = Self.axis(
      drawing.minX ... drawing.maxX,
      room: room.width / zoom,
      zoom: zoom,
    ),
      let down = Self.axis(drawing.minY ... drawing.maxY, room: room.height / zoom, zoom: zoom)
    else {
      return nil
    }

    self.across = across.offset(by: -(room.minX - clip.minX) / zoom)
    self.down = down.offset(by: -(room.minY - clip.minY) / zoom)
    self.zoom = zoom
  }

  /// Where the room's start may go along one axis, in the drawing's units.
  private static func axis(
    _ drawing: ClosedRange<CGFloat>,
    room: CGFloat,
    zoom: CGFloat,
  ) -> ClosedRange<CGFloat>? {
    let kept = min(strip / zoom, drawing.upperBound - drawing.lowerBound)
    guard room >= kept else {
      return nil
    }

    // Least: the room's end leaves the kept length past the drawing's start. Greatest: the
    // room's start leaves the kept length before the drawing's end.
    return drawing.lowerBound + kept - room ... drawing.upperBound - kept
  }

  /// The origin at one end on each axis.
  func origin(
    across: End,
    down: End,
  ) -> CGPoint {
    CGPoint(x: self.across.at(across), y: self.down.at(down))
  }

  /// The given origin held within the limits, as a zoom about a point that would take the
  /// room past them leaves it.
  func clamped(_ origin: CGPoint) -> CGPoint {
    CGPoint(
      x: min(max(origin.x, across.lowerBound), across.upperBound),
      y: min(max(origin.y, down.lowerBound), down.upperBound),
    )
  }

  /// How far one origin is from another, on screen, on the axis where it is further.
  func miss(
    _ origin: CGPoint,
    from expected: CGPoint,
  ) -> CGFloat {
    max(abs(origin.x - expected.x), abs(origin.y - expected.y)) * zoom
  }

  /// How far the origin is outside the limits, on screen; zero inside them.
  func overshoot(_ origin: CGPoint) -> CGFloat {
    miss(origin, from: clamped(origin))
  }
}

extension ClosedRange<CGFloat> {
  fileprivate func offset(by amount: CGFloat) -> ClosedRange<CGFloat> {
    lowerBound + amount ... upperBound + amount
  }

  /// The bound at one end.
  func at(_ end: RoamLimits.End) -> CGFloat {
    end == .least ? lowerBound : upperBound
  }
}

extension CanvasScrollView {
  /// The room, in the view's own points: the part of the clip view that neither the window's
  /// bars nor an always-shown scroll bar covers. Such a bar sits over the clip view's right or
  /// bottom edge, or beside it, which leaves the clip view smaller.
  var roomOnScreen: CGRect {
    let clip = contentView.frame
    let insets = contentInsets
    var room = CGRect(
      x: clip.minX + insets.left,
      y: clip.minY + insets.top,
      width: clip.width - insets.left - insets.right,
      height: clip.height - insets.top - insets.bottom,
    )
    guard scrollerStyle == .legacy else {
      return room
    }

    if hasVerticalScroller, let bar = verticalScroller, !bar.isHidden {
      room.size.width = min(room.maxX, bar.frame.minX) - room.minX
    }
    if hasHorizontalScroller, let bar = horizontalScroller, !bar.isHidden {
      room.size.height = min(room.maxY, bar.frame.minY) - room.minY
    }
    return room
  }

  /// How much of the drawing the room the window's bars leave shows, in the drawing's units:
  /// across and down. Zero or less on an axis where the drawing has left the room.
  var drawingInRoom: CGSize {
    let shown = contentView.bounds
    let insets = contentInsets
    let roomStart = CGPoint(
      x: shown.minX + insets.left / magnification,
      y: shown.minY + insets.top / magnification,
    )
    let roomEnd = CGPoint(
      x: shown.maxX - insets.right / magnification,
      y: shown.maxY - insets.bottom / magnification,
    )
    let frame = drawing.frame
    return CGSize(
      width: min(roomEnd.x, frame.maxX) - max(roomStart.x, frame.minX),
      height: min(roomEnd.y, frame.maxY) - max(roomStart.y, frame.minY),
    )
  }

  /// How far the range AppKit's own scrolling travels over (`documentRect`), as the clip
  /// view's bounds origin, is from the given limits at its worst end, on screen. AppKit lets
  /// the room's start go from the rectangle's start to where the room's end meets the
  /// rectangle's end; the room is the clip view's bounds less the window's bars.
  func scrollRangeMiss(from limits: RoamLimits) -> CGFloat {
    let range = contentView.documentRect
    let shown = contentView.bounds
    let insets = contentInsets
    let zoom = magnification
    let ends = [
      range.minX - insets.left / zoom - limits.across.lowerBound,
      range.maxX + insets.right / zoom - shown.width - limits.across.upperBound,
      range.minY - insets.top / zoom - limits.down.lowerBound,
      range.maxY + insets.bottom / zoom - shown.height - limits.down.upperBound,
    ]
    return (ends.map(\.magnitude).max() ?? 0) * zoom
  }

  /// Whether the rectangle AppKit scrolls over is a real one that covers the whole drawing:
  /// never null, never infinite, never smaller than the drawing.
  var scrollRangeIsSane: Bool {
    let range = contentView.documentRect
    let frame = drawing.frame
    let numbers = [range.minX, range.minY, range.width, range.height]
    return !range.isNull
      && !range.isInfinite
      && numbers.allSatisfy(\.isFinite)
      && range.minX <= frame.minX
      && range.minY <= frame.minY
      && range.maxX >= frame.maxX
      && range.maxY >= frame.maxY
  }
}

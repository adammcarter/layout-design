import CanvasRender
import CoreGeometry
import CoreGraphics

/// Where the canvas goes to show items a change from outside added, or the items the changes
/// chip shows: worked out from their frames and the part of the scene in view, both in the
/// scene's units, and the zoom.
struct CanvasReveal {
  /// The part of the scene to show, in the scene's units.
  let area: Rect

  /// The zoom to show it at, never above the zoom the canvas has.
  let zoom: CGFloat

  /// None while any added item is at least partly in view, or none was added. Else, when the
  /// items with the margin Zoom to Fit leaves fit in view, the view panned at the same zoom by
  /// the least that shows them; when they do not, the items with that margin and what was in
  /// view, at the zoom that shows both, as far down as the smallest zoom.
  @MainActor
  init?(
    showing added: [Rect],
    from visible: Rect,
    at zoom: CGFloat,
  ) {
    self.init(showing: added, from: visible, at: zoom, keepingView: true)
  }

  /// Where to show items changed out of view, as the changes chip asks: as for added items, but
  /// when they do not fit in view, the items with the margin alone, at the zoom that shows them,
  /// never above the zoom the canvas has.
  @MainActor
  init?(
    showingChanged changed: [Rect],
    from visible: Rect,
    at zoom: CGFloat,
  ) {
    self.init(showing: changed, from: visible, at: zoom, keepingView: false)
  }

  /// Where to show items a line of Recent Changes asks for, always at the zoom the canvas has:
  /// none while every one is wholly in view; else, on each axis, the least pan that brings them
  /// with the margin Zoom to Fit leaves wholly into view, or, where they do not fit, the pan that
  /// centres them. Part of one being in view already moves it all the same.
  @MainActor
  init?(
    showingWhole items: [Rect],
    from visible: Rect,
    at zoom: CGFloat,
  ) {
    let isAllInView = items.allSatisfy { frame in
      frame.minX >= visible.minX && frame.maxX <= visible.maxX
        && frame.minY >= visible.minY && frame.maxY <= visible.maxY
    }
    guard let first = items.first, !isAllInView else {
      return nil
    }

    let margin = CanvasArea.margin
    let wanted = items.dropFirst()
      .reduce(first) { bounds, frame in
        bounds.union(frame)
      }
      .insetBy(horizontal: -margin, vertical: -margin)
    area = visible.offsetBy(
      horizontal: Self.shift(from: visible.minX, visible.maxX, to: wanted.minX, wanted.maxX),
      vertical: Self.shift(from: visible.minY, visible.maxY, to: wanted.minY, wanted.maxY),
    )
    self.zoom = zoom
  }

  /// Where to show every item a burst of changes follows, at the zoom the canvas has: none when
  /// together they do not fit in view. Else, on each axis, the least pan that brings them wholly
  /// into view with the margin Zoom to Fit leaves, or as much of it as the room left takes.
  @MainActor
  init?(
    showingTogether items: [Rect],
    from visible: Rect,
    at zoom: CGFloat,
  ) {
    guard let first = items.first else {
      return nil
    }

    let bounds = items.dropFirst().reduce(first) { bounds, frame in
      bounds.union(frame)
    }
    let room = (
      width: visible.size.width - bounds.size.width,
      height: visible.size.height - bounds.size.height,
    )
    guard room.width >= 0, room.height >= 0 else {
      return nil
    }

    let wanted = bounds.insetBy(
      horizontal: -min(CanvasArea.margin, room.width / 2),
      vertical: -min(CanvasArea.margin, room.height / 2),
    )
    area = visible.offsetBy(
      horizontal: Self.leastShift(from: visible.minX, visible.maxX, to: wanted.minX, wanted.maxX),
      vertical: Self.leastShift(from: visible.minY, visible.maxY, to: wanted.minY, wanted.maxY),
    )
    self.zoom = zoom
  }

  @MainActor
  private init?(
    showing items: [Rect],
    from visible: Rect,
    at zoom: CGFloat,
    keepingView isKeepingView: Bool,
  ) {
    let isAnyOutOfView = items.contains { frame in
      !frame.intersects(visible)
    }
    guard let first = items.first, isAnyOutOfView else {
      return nil
    }

    let margin = CanvasArea.margin
    let wanted = items.dropFirst()
      .reduce(first) { bounds, frame in
        bounds.union(frame)
      }
      .insetBy(horizontal: -margin, vertical: -margin)
    if wanted.size.width <= visible.size.width, wanted.size.height <= visible.size.height {
      area = visible.offsetBy(
        horizontal: Self.leastShift(from: visible.minX, visible.maxX, to: wanted.minX, wanted.maxX),
        vertical: Self.leastShift(from: visible.minY, visible.maxY, to: wanted.minY, wanted.maxY),
      )
      self.zoom = zoom
      return
    }

    area = isKeepingView ? visible.union(wanted) : wanted
    self.zoom = CanvasScrollView.fittingMagnification(
      of: CGSize(width: area.size.width, height: area.size.height),
      in: CGSize(width: visible.size.width * zoom, height: visible.size.height * zoom),
      upTo: zoom,
    )
  }

  /// The least shift along one axis that brings a stretch into the view, or, for a stretch
  /// longer than the view, the shift that centres it.
  private static func shift(
    from start: Double,
    _ end: Double,
    to wantedStart: Double,
    _ wantedEnd: Double,
  ) -> Double {
    guard wantedEnd - wantedStart > end - start else {
      return leastShift(from: start, end, to: wantedStart, wantedEnd)
    }

    return (wantedStart + wantedEnd) / 2 - (start + end) / 2
  }

  /// The least shift along one axis that brings a stretch no longer than the view into it.
  private static func leastShift(
    from start: Double,
    _ end: Double,
    to wantedStart: Double,
    _ wantedEnd: Double,
  ) -> Double {
    if wantedStart < start {
      return wantedStart - start
    }
    if wantedEnd > end {
      return wantedEnd - end
    }
    return 0
  }
}

import AppKit
import Testing
@testable import CanvasView

/// The room past the drawing: the canvas can be moved over the drawing until only a strip of
/// it is left in the room, on every side and at every zoom, and stays where it is left.
@MainActor
struct CanvasRoamTests {
  /// Where a pan leaves a drawing that fits, worked out for the room below.
  enum Start: CustomTestStringConvertible {
    /// Off the middle, with the middle of the room still over the drawing.
    case offMiddle
    /// As far up and left as it goes.
    case farCorner

    var testDescription: String {
      "\(self)"
    }
  }

  /// Bars on every side, so a sum that leaves one out shows: in the 800 by 600 window the
  /// room is 750 by 520 and starts 40 across and 60 down.
  static let bars = NSEdgeInsets(top: 60, left: 40, bottom: 20, right: 10)

  /// Further than any limit, at any zoom.
  static let far: CGFloat = 1_000_000

  /// A drawing that fits the room, one wider than it, one taller and one bigger both ways.
  nonisolated static let drawings = [
    CGSize(width: 330, height: 170),
    CGSize(width: 1600, height: 300),
    CGSize(width: 300, height: 1600),
    CGSize(width: 1600, height: 1200),
  ]

  /// Off the middle of the 330 by 170 drawing in the room above: its middle is over the
  /// drawing's point 250 across and 120 down. Opened, it is over 165 across and 85 down.
  static let offMiddle = CGPoint(x: -165, y: -200)

  static func pan(
    _ view: CanvasScrollView,
    to start: Start,
  ) {
    NotificationCenter.default.post(
      name: NSScrollView.willStartLiveScrollNotification,
      object: view,
    )
    switch start {
    case .offMiddle:
      view.drawing.scroll(offMiddle)
    case .farCorner:
      view.drawing.scroll(CGPoint(x: -far, y: -far))
    }
  }

  @Test(arguments: drawings, [0.1, 1, 4] as [CGFloat])
  func `the room goes past the drawing on every side until only a strip is left`(
    drawing: CGSize,
    zoom: CGFloat,
  ) throws {
    let view = CanvasScrollView.laidOut(
      width: drawing.width,
      height: drawing.height,
      insets: Self.bars,
    )
    view.magnification = zoom
    let limits = try #require(RoamLimits(of: view))

    view.drawing.scroll(CGPoint(x: -Self.far, y: -Self.far))
    let least = view.contentView.bounds.origin
    view.drawing.scroll(CGPoint(x: Self.far, y: Self.far))
    let greatest = view.contentView.bounds.origin

    let leastMiss = limits.miss(least, from: limits.origin(across: .least, down: .least))
    let greatestMiss = limits.miss(
      greatest,
      from: limits.origin(across: .greatest, down: .greatest),
    )
    #expect(leastMiss < 0.5, "up and left it stops at \(least); the limits are \(limits)")
    #expect(greatestMiss < 0.5, "down and right it stops at \(greatest); they are \(limits)")
  }

  @Test
  func `the canvas never stretches past its limits and springs back, on either axis`() {
    let view = CanvasScrollView.laidOut(width: 330, height: 170)

    #expect(view.horizontalScrollElasticity == .none)
    #expect(view.verticalScrollElasticity == .none)
  }

  @Test(arguments: [CGSize(width: 500, height: 400), CGSize(width: 1200, height: 900)])
  func `after the person pans, a new size of window leaves the drawing where it is`(
    window: CGSize,
  ) throws {
    let view = CanvasScrollView.laidOut(width: 330, height: 170, insets: Self.bars)
    let wanted = CGPoint(x: 100, y: -50)
    NotificationCenter.default.post(
      name: NSScrollView.willStartLiveScrollNotification,
      object: view,
    )
    view.drawing.scroll(wanted)
    let moved = view.contentView.bounds.origin
    try #require(abs(moved.x - wanted.x) < 0.01, "the pan left it at \(moved.x) across")
    try #require(abs(moved.y - wanted.y) < 0.01, "the pan left it at \(moved.y) down")

    view.resize(to: window)

    let shown = view.contentView.bounds.origin
    #expect(abs(shown.x - wanted.x) < 0.01, "it shows from \(shown.x) across")
    #expect(abs(shown.y - wanted.y) < 0.01, "it shows from \(shown.y) down")
  }

  @Test(arguments: [RoamLimits.End.least, .greatest])
  func `after the person pans to a limit, a smaller window pulls in only to its new limit`(
    end: RoamLimits.End,
  ) throws {
    let view = CanvasScrollView.laidOut(width: 330, height: 170, insets: Self.bars)
    NotificationCenter.default.post(
      name: NSScrollView.willStartLiveScrollNotification,
      object: view,
    )
    let far = end == .least ? -Self.far : Self.far
    view.drawing.scroll(CGPoint(x: far, y: far))
    let before = view.contentView.bounds.origin
    let old = try #require(RoamLimits(of: view))
    let atLimit = old.miss(before, from: old.origin(across: end, down: end))
    try #require(atLimit < 0.5, "the pan stopped at \(before); the limits are \(old)")

    view.resize(to: CGSize(width: 500, height: 400))

    let new = try #require(RoamLimits(of: view))
    let shown = view.contentView.bounds.origin
    let expected = new.clamped(before)
    #expect(new.miss(shown, from: expected) < 0.5, "it shows from \(shown), not \(expected)")
  }

  @Test(arguments: [Start.offMiddle, .farCorner], [0.25, 2, 4] as [CGFloat])
  func `a zoom by the control holds the middle of the room still, within the limits`(
    start: Start,
    zoom: CGFloat,
  ) throws {
    let view = CanvasScrollView.laidOut(width: 330, height: 170, insets: Self.bars)
    let opened = view.contentView.bounds.origin
    Self.pan(view, to: start)
    let moved = view.contentView.bounds.origin
    let before = try #require(RoamLimits(of: view))
    let wanted = start == .offMiddle ? Self.offMiddle : before.origin(across: .least, down: .least)
    try #require(
      before.miss(moved, from: wanted) < 0.5,
      "the pan left it at \(moved), from \(opened)",
    )
    let held = view.pointUnderMiddle

    view.zoom(to: zoom)

    // The room's middle is 40 + 750 / 2 across and 60 + 520 / 2 down the view.
    let holding = CGPoint(x: held.x - 415 / zoom, y: held.y - 320 / zoom)
    let after = try #require(RoamLimits(of: view))
    let expected = after.clamped(holding)
    let shown = view.contentView.bounds.origin
    #expect(abs(view.magnification - zoom) < 0.0001, "it is at \(view.magnification)")
    #expect(after.miss(shown, from: expected) < 0.5, "it shows from \(shown), not \(expected)")
  }

  @Test(arguments: [0.5, 2] as [CGFloat])
  func `a pinch holds the point under the fingers still, once the person has panned`(
    zoom: CGFloat,
  ) throws {
    let view = CanvasScrollView.laidOut(width: 330, height: 170, insets: Self.bars)
    Self.pan(view, to: .offMiddle)
    let moved = view.contentView.bounds.origin
    try #require(abs(moved.x - Self.offMiddle.x) < 0.01, "the pan left it at \(moved.x) across")
    try #require(abs(moved.y - Self.offMiddle.y) < 0.01, "the pan left it at \(moved.y) down")
    // A point of the drawing near its bottom-right corner, off the middle of the room.
    let fingers = CGPoint(x: 300, y: 150)
    let before = view.convert(fingers, from: view.drawing)

    NotificationCenter.default.post(
      name: NSScrollView.willStartLiveMagnifyNotification,
      object: view,
    )
    view.setMagnification(zoom, centeredAt: fingers)

    let after = view.convert(fingers, from: view.drawing)
    #expect(abs(after.x - before.x) < 0.5, "the point moved \(after.x - before.x) across")
    #expect(abs(after.y - before.y) < 0.5, "the point moved \(after.y - before.y) down")
  }

  @Test(arguments: [Start.offMiddle, .farCorner], [0.25, 2, 4] as [CGFloat])
  func `a gliding zoom by the control holds the middle of the room, within the limits`(
    start: Start,
    zoom: CGFloat,
  ) throws {
    // In a window, where a zoom by the control glides. The room is 800 by 540, 60 down.
    let stage = GlideStage(width: 330, height: 170, topInset: 60)
    defer {
      stage.close()
    }
    let before = try #require(RoamLimits(of: stage.view))
    // Off the middle, the room's middle is over the drawing's point 250 across, 120 down.
    let wanted = start == .offMiddle
      ? CGPoint(x: -150, y: -210)
      : before.origin(across: .least, down: .least)
    NotificationCenter.default.post(
      name: NSScrollView.willStartLiveScrollNotification,
      object: stage.view,
    )
    stage.view.drawing.scroll(start == .offMiddle ? wanted : CGPoint(x: -Self.far, y: -Self.far))
    let moved = stage.view.contentView.bounds.origin
    try #require(before.miss(moved, from: wanted) < 0.5, "the pan left it at \(moved)")
    let held = stage.view.pointUnderMiddle

    stage.zoom.zoom(to: zoom)
    _ = stage.play()

    let after = try #require(RoamLimits(of: stage.view))
    let expected = after.clamped(CGPoint(x: held.x - 400 / zoom, y: held.y - 330 / zoom))
    let shown = stage.view.contentView.bounds.origin
    #expect(abs(stage.view.magnification - zoom) < 0.0001, "it is at \(stage.view.magnification)")
    #expect(after.miss(shown, from: expected) < 0.5, "it rests at \(shown), not \(expected)")
  }
}

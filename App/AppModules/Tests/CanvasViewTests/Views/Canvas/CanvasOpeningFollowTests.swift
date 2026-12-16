import AppKit
import Testing
@testable import CanvasView

/// Until the person first pans or zooms, the canvas puts the opening view back whenever the
/// window's room or the drawing's size changes: 100%, in the middle on an axis the drawing
/// fits, else from its start. After that the view is theirs.
@MainActor
struct CanvasOpeningFollowTests {
  /// What happens to a canvas before its drawing changes size.
  enum Move: CaseIterable {
    /// Its zoom is changed, but not by the person.
    case none
    /// The person pinches.
    case pinch
    /// The person picks a zoom with a control.
    case control

    @MainActor
    func make(on view: CanvasScrollView) {
      switch self {
      case .none:
        view.magnification = 2
      case .pinch:
        NotificationCenter.default.post(
          name: NSScrollView.willStartLiveMagnifyNotification,
          object: view,
        )
        view.magnification = 2
      case .control:
        view.zoom(to: 2)
      }
    }
  }

  private static let bars = NSEdgeInsets(top: 60, left: 40, bottom: 0, right: 0)

  /// Close enough to 100% that the zoom a fit gives a drawing one point too big, 99.9%, is
  /// not mistaken for it.
  private static func isActualSize(_ magnification: CGFloat) -> Bool {
    abs(magnification - 1) < 0.0001
  }

  /// Moves the view away from where it opened without the person: a zoom and a scroll that
  /// no pan or pinch made. Only putting the opening view back undoes it.
  private static func displace(_ view: CanvasScrollView) {
    view.magnification = 2
    view.contentView.scroll(to: CGPoint(x: 300, y: 200))
    view.reflectScrolledClipView(view.contentView)
  }

  @Test(
    arguments: [
      Placing(width: 400, height: 300, across: .start, down: .start),
      Placing(width: 1000, height: 700, across: .start, down: .start),
      Placing(width: 1601, height: 1199, across: .middle, down: .start),
      Placing(width: 1599, height: 1201, across: .start, down: .middle),
      Placing(width: 2000, height: 1500, across: .middle, down: .middle),
    ],
  )
  func `until the person pans or zooms, a new size of window puts the opening view back`(
    window: Placing,
  ) {
    let view = CanvasScrollView.laidOut(width: 1600, height: 1200)
    Self.displace(view)

    view.resize(to: window.size)

    let miss = view.miss(across: window.across, down: window.down)
    #expect(Self.isActualSize(view.magnification), "it is at \(view.magnification)")
    #expect(abs(miss.x) < 0.5, "its \(window.across) is \(miss.x) points out across")
    #expect(abs(miss.y) < 0.5, "its \(window.down) is \(miss.y) points out down")
  }

  @Test(
    arguments: [
      Placing(width: 1600, height: 1200, across: .start, down: .start),
      Placing(width: 1600, height: 300, across: .start, down: .middle),
      Placing(width: 330, height: 170, across: .middle, down: .middle),
    ],
  )
  func `until the person pans or zooms, the opening view is put back as the bars arrive`(
    drawing: Placing,
  ) {
    let view = CanvasScrollView.laidOut(width: drawing.width, height: drawing.height)

    view.contentInsets = Self.bars
    view.layoutSubtreeIfNeeded()

    let miss = view.miss(across: drawing.across, down: drawing.down)
    #expect(Self.isActualSize(view.magnification), "it is at \(view.magnification)")
    #expect(abs(miss.x) < 0.5, "its \(drawing.across) is \(miss.x) points out across")
    #expect(abs(miss.y) < 0.5, "its \(drawing.down) is \(miss.y) points out down")
  }

  @Test(
    arguments: [
      NSScrollView.willStartLiveScrollNotification,
      NSScrollView.didLiveScrollNotification,
      NSScrollView.willStartLiveMagnifyNotification,
    ],
  )
  func `after the person pans or zooms, a new size of window leaves the view where it is`(
    signal: Notification.Name,
  ) {
    let view = CanvasScrollView.laidOut(width: 1600, height: 1200)
    view.resize(to: CGSize(width: 1000, height: 700))
    #expect(Self.isActualSize(view.magnification), "before, it is at \(view.magnification)")

    NotificationCenter.default.post(name: signal, object: view)
    view.contentView.scroll(to: CGPoint(x: 300, y: 200))
    view.reflectScrolledClipView(view.contentView)
    view.resize(to: CGSize(width: 900, height: 650))

    let shown = view.contentView.bounds.origin
    #expect(Self.isActualSize(view.magnification), "after, it is at \(view.magnification)")
    #expect(abs(shown.x - 300) < 0.01, "it shows from \(shown.x) across")
    #expect(abs(shown.y - 200) < 0.01, "it shows from \(shown.y) down")
  }

  @Test
  func `another canvas being panned does not stop this one putting its opening view back`() {
    let view = CanvasScrollView.laidOut(width: 1600, height: 1200)
    let other = CanvasScrollView.laidOut(width: 1600, height: 1200)
    Self.displace(view)

    NotificationCenter.default.post(
      name: NSScrollView.willStartLiveScrollNotification,
      object: other,
    )
    view.resize(to: CGSize(width: 1000, height: 700))

    let miss = view.miss(across: .start, down: .start)
    #expect(Self.isActualSize(view.magnification), "it is at \(view.magnification)")
    #expect(abs(miss.x) < 0.5 && abs(miss.y) < 0.5, "it is \(miss) from its start")
  }

  @Test(
    arguments: [
      Placing(width: 330, height: 170, across: .middle, down: .middle),
      Placing(width: 1600, height: 300, across: .start, down: .middle),
      Placing(width: 300, height: 2400, across: .middle, down: .start),
      Placing(width: 1600, height: 1200, across: .start, down: .start),
    ],
  )
  func `until the person pans or zooms, a drawing that changes size is shown as it opens`(
    drawing: Placing,
  ) {
    let view = CanvasScrollView.laidOut(width: 800, height: 600)
    Self.displace(view)

    view.scene = GlideStage.scene(width: drawing.width, height: drawing.height)
    view.layoutSubtreeIfNeeded()

    let miss = view.miss(across: drawing.across, down: drawing.down)
    #expect(view.drawing.frame.size == drawing.size)
    #expect(Self.isActualSize(view.magnification), "it is at \(view.magnification)")
    #expect(abs(miss.x) < 0.5, "its \(drawing.across) is \(miss.x) points out across")
    #expect(abs(miss.y) < 0.5, "its \(drawing.down) is \(miss.y) points out down")
  }

  @Test(arguments: Move.allCases)
  func `a drawing that changes size goes back to 100% only if the person has not zoomed`(
    move: Move,
  ) {
    let view = CanvasScrollView.laidOut(width: 800, height: 600)
    move.make(on: view)

    view.scene = GlideStage.scene(width: 1600, height: 1200)
    view.layoutSubtreeIfNeeded()

    let expected: CGFloat = move == .none ? 1 : 2
    #expect(abs(view.magnification - expected) < 0.0001, "it is at \(view.magnification)")
  }

  @Test
  func `after a zoom by the control from where it opened, the zoom outlasts a new window`() {
    let view = CanvasScrollView.laidOut(width: 1600, height: 600)
    let zoom = CanvasZoom()
    zoom.attach(to: view)

    zoom.zoomIn()
    view.resize(to: CGSize(width: 400, height: 300))

    #expect(abs(view.magnification - 1.25) < 0.0001, "it is at \(view.magnification)")
    #expect(abs(zoom.scale - 1.25) < 0.0001, "the zoom reads \(zoom.scale)")
  }
}

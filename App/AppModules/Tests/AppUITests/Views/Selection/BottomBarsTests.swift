import AppKit
import CoreDiagram
import CoreGeometry
import SwiftUI
import Testing
@testable import AppUI
@testable import CanvasView

/// The selection bar in a window's content, hosted in a window that is never shown: at the
/// bottom middle, beside the zoom pill, still while the canvas moves, there whenever something is
/// selected and nothing is typed, dimmed while the window is busy, and leaving the keyboard
/// focus with the canvas. A window that is never shown builds no accessibility tree and keeps no
/// tooltip on the system's views, so the bars are found as the system draws them: the selection
/// bar's buttons are 28 by 26 points, the zoom pill's 26 by 24.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct BottomBarsTests {
  /// A hosted window's content, the window's diagram and its canvas.
  @MainActor
  struct Stage {
    let hosted: HostedWindow
    let live: LiveDiagram
    let canvas: CanvasScrollView

    /// The view the selection bar is drawn in, if it shows.
    var bar: NSView? {
      BottomBarsTests.holders(of: CGSize(width: 28, height: 26), in: hosted).first
    }

    /// The view the zoom pill is drawn in.
    var pill: NSView? {
      BottomBarsTests.holders(of: CGSize(width: 26, height: 24), in: hosted).first
    }
  }

  /// A window's content over `SelectionStage.placed()` with the named items selected, in a
  /// titled window of the width whose content runs under its title bar, and its canvas.
  private static func hosted(
    selecting names: [String] = ["api"],
    width: CGFloat = 800,
    animates: Bool = false,
  ) throws -> Stage {
    let live = try LiveDiagram(diagram: SelectionStage.placed(), measurer: MockTextMeasurer())
    try ArrangeStage.select(names, in: live)
    let hosted = HostedWindow(DiagramWindowContentStandIn(live: live, animates: animates))
    hosted.window.setContentSize(CGSize(width: width, height: 600))
    hosted.layout()
    let canvases = descendants(of: hosted.host).compactMap { view in
      view as? CanvasScrollView
    }
    let canvas = try #require(canvases.first)
    return Stage(hosted: hosted, live: live, canvas: canvas)
  }

  /// Every view under the view, depth first.
  private static func descendants(of view: NSView) -> [NSView] {
    view.subviews.flatMap { subview in
      [subview] + descendants(of: subview)
    }
  }

  /// The views over the canvas that hold the system's own push buttons of the size.
  static func holders(
    of size: CGSize,
    in hosted: HostedWindow,
  ) -> [NSView] {
    hosted.host.subviews.filter { view in
      !buttons(of: size, in: view).isEmpty
    }
  }

  /// The system's own push buttons of the size in the view, left to right.
  private static func buttons(
    of size: CGSize = CGSize(width: 28, height: 26),
    in view: NSView,
  ) -> [NSButton] {
    descendants(of: view).compactMap { view in
      view as? NSButton
    }.filter { button in
      !(button is NSPopUpButton) && button.frame.size == size
    }
  }

  /// The system's own controls in the view: its menus and its buttons.
  private static func controls(in view: NSView) -> [NSControl] {
    descendants(of: view).compactMap { view in
      view as? NSButton
    }
  }

  /// The view's frame in the window's content, in points from its top-left corner.
  private static func frame(
    of view: NSView,
    in hosted: HostedWindow,
  ) throws -> CGRect {
    let superview = try #require(view.superview)
    let inHost = hosted.host.convert(view.frame, from: superview)
    let host = hosted.host
    return CGRect(
      x: inHost.minX,
      y: host.isFlipped ? inHost.minY : host.bounds.height - inHost.maxY,
      width: inHost.width,
      height: inHost.height,
    )
  }

  /// Whether two rectangles are the same within half a point.
  private static func isClose(
    _ one: CGRect,
    _ other: CGRect,
  ) -> Bool {
    abs(one.minX - other.minX) < 0.5 && abs(one.minY - other.minY) < 0.5
      && abs(one.width - other.width) < 0.5 && abs(one.height - other.height) < 0.5
  }

  // MARK: Where

  @Test(arguments: [CGFloat(800), 400])
  func `the bar sits at the bottom where the position puts it beside the zoom pill`(
    width: CGFloat,
  ) throws {
    let stage = try Self.hosted(width: width)
    let bar = try Self.frame(of: #require(stage.bar), in: stage.hosted)
    let pill = try Self.frame(of: #require(stage.pill), in: stage.hosted)
    let window = stage.hosted.host.bounds.size
    try #require(window.width == width)

    let expected = SelectionBarPosition.frame(in: window, pill: pill, bar: bar.size)

    #expect(Self.isClose(bar, expected), "\(bar) is not \(expected)")
    #expect(abs(window.height - pill.maxY - 20) < 0.5)
    #expect(abs(bar.maxY - pill.maxY) < 0.5)
    #expect(bar.minX >= pill.maxX + 12 - 0.5)
  }

  @Test
  func `the bar stays put when the canvas pans and zooms and the box moves`() throws {
    let stage = try Self.hosted()
    let view = try #require(stage.bar)
    let before = try Self.frame(of: view, in: stage.hosted)
    let canvas = stage.canvas
    let shown = canvas.contentView.bounds.origin

    canvas.contentView.scroll(to: CGPoint(x: shown.x + 150, y: shown.y + 90))
    canvas.reflectScrolledClipView(canvas.contentView)
    canvas.magnification = 2
    var moved = stage.live.diagram
    var api = try SelectionStage.shape("api", in: moved)
    api.position = DiagramPosition(point: Point(x: 300, y: 200), isPlacedByPerson: true)
    moved = try moved.applying([.changeShape(api)])
    stage.live.load(DiagramDocument(diagram: moved), undoManager: UndoManager(), isEditable: true)
    stage.hosted.layout()

    let after = try #require(stage.bar)
    #expect(after === view)
    #expect(try Self.frame(of: after, in: stage.hosted) == before)
  }

  // MARK: When

  @Test(arguments: [["api"], ["note-1"], ["api--oval"], ["words"], ["api", "oval", "note-1"]])
  func `anything selected shows the bar`(names: [String]) throws {
    let stage = try Self.hosted(selecting: names)

    let bar = try #require(stage.bar)

    #expect(Self.buttons(in: bar).count == stage.live.barControls?.items.count { item in
      if case .action = item {
        return true
      }
      return false
    })
  }

  @Test
  func `selecting nothing takes the bar away`() throws {
    let stage = try Self.hosted()
    try #require(stage.bar != nil)

    stage.live.select([])
    stage.hosted.layout()

    #expect(stage.bar == nil)
    #expect(stage.pill != nil)
  }

  @Test
  func `with animations on the bar leaves by its transition, not at once`() throws {
    let stage = try Self.hosted(animates: true)
    try #require(stage.bar != nil)

    stage.live.select([])
    stage.hosted.layout()

    #expect(stage.bar != nil)
  }

  @Test
  func `while a text is edited in place the bar is away`() throws {
    let stage = try Self.hosted()
    try #require(stage.bar != nil)

    try stage.live.beginTextEdit(of: DropStage.identifier("api"))
    stage.hosted.layout()

    #expect(stage.bar == nil)
  }

  @Test
  func `while a drag is under way the bar stays with every control dimmed`() throws {
    let stage = try Self.hosted()
    let live = stage.live
    let middle = try DropStage.middle(of: "api", in: live)
    let shown = try #require(stage.bar)
    let ready = Self.controls(in: shown)
    let isReady = ready.allSatisfy { control in
      control.isEnabled
    }
    try #require(isReady)

    live.pointer(.pressed(point: middle, slop: 3, extending: false))
    live.pointer(.moved(to: DropStage.moved(middle, by: 30, 40)))
    stage.hosted.layout()

    let dimmed = try #require(stage.bar)
    let controls = Self.controls(in: dimmed)
    #expect(controls.count == 5)
    let isDimmed = controls.allSatisfy { control in
      !control.isEnabled
    }
    #expect(isDimmed)
  }

  @Test
  func `a document window hands its own diagram to the bar`() throws {
    let hosted = try HostedWindow(DiagramWindow(
      document: DiagramDocument(diagram: SelectionStage.placed()),
      isEditable: true,
    ))
    hosted.layout()
    let canvases = Self.descendants(of: hosted.host).compactMap { view in
      view as? CanvasScrollView
    }
    let live = try #require(canvases.first?.editing as? LiveDiagram)
    try #require(Self.holders(of: CGSize(width: 28, height: 26), in: hosted).isEmpty)

    try ArrangeStage.select(["api"], in: live)
    hosted.layout()

    #expect(Self.holders(of: CGSize(width: 28, height: 26), in: hosted).count == 1)
  }

  // MARK: The focus

  @Test(arguments: [0, 1, 2])
  func `each of the bar's buttons leaves the keyboard focus with the canvas`(button: Int) throws {
    let stage = try Self.hosted()
    try #require(stage.hosted.window.makeFirstResponder(stage.canvas))
    let bar = try #require(stage.bar)
    let buttons = Self.buttons(in: bar)
    try #require(buttons.count == 3)

    buttons[button].performClick(nil)
    stage.hosted.layout()

    #expect(stage.hosted.window.firstResponder === stage.canvas)
  }

  @Test
  func `the bar's Connect arms the arrow, takes the bar away and hands the canvas Escape`() throws {
    let stage = try Self.hosted()
    let bar = try #require(stage.bar)
    let buttons = Self.buttons(in: bar)
    try #require(buttons.count == 3)

    buttons[1].performClick(nil)
    stage.hosted.layout()

    #expect(stage.live.session.isLinkArmed)
    #expect(stage.canvas.onCancelLink != nil)
    #expect(stage.bar == nil)
  }
}

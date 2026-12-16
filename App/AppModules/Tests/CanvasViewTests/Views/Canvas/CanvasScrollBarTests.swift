import AppKit
import Testing
@testable import CanvasView

/// Which scroll bars the canvas has. Always-shown bars take room, so an axis has one only
/// where the drawing, at its zoom, is bigger than the room; overlay bars take none, so both
/// axes keep theirs. Every test sets the style itself, whatever the Mac's own setting is.
@MainActor
struct CanvasScrollBarTests {
  /// A drawing at a zoom in the 800 by 600 window, and the always-shown bars it has.
  struct Sizing: CustomTestStringConvertible {
    let drawing: CGSize
    let zoom: CGFloat
    let across: Bool
    let down: Bool

    var testDescription: String {
      "\(Int(drawing.width)) by \(Int(drawing.height)) at \(zoom)"
    }
  }

  nonisolated static let sizings = [
    Sizing(drawing: CGSize(width: 330, height: 170), zoom: 1, across: false, down: false),
    Sizing(drawing: CGSize(width: 1600, height: 300), zoom: 1, across: true, down: false),
    Sizing(drawing: CGSize(width: 300, height: 1600), zoom: 1, across: false, down: true),
    Sizing(drawing: CGSize(width: 1600, height: 1200), zoom: 1, across: true, down: true),
    Sizing(drawing: CGSize(width: 1600, height: 1200), zoom: 0.25, across: false, down: false),
    Sizing(drawing: CGSize(width: 330, height: 170), zoom: 4, across: true, down: true),
  ]

  /// The bars the view has, across and down.
  static func bars(of view: CanvasScrollView) -> String {
    "across \(view.hasHorizontalScroller), down \(view.hasVerticalScroller)"
  }

  @Test(arguments: sizings)
  func `always-shown bars show only where the drawing at its zoom is bigger than the room`(
    sizing: Sizing,
  ) {
    let view = CanvasScrollView.laidOut(
      width: sizing.drawing.width,
      height: sizing.drawing.height,
      style: .legacy,
    )

    view.magnification = sizing.zoom

    #expect(view.hasHorizontalScroller == sizing.across, "it has bars \(Self.bars(of: view))")
    #expect(view.hasVerticalScroller == sizing.down, "it has bars \(Self.bars(of: view))")
  }

  @Test(arguments: sizings)
  func `overlay bars stay on both axes, whatever the drawing's size`(sizing: Sizing) {
    let view = CanvasScrollView.laidOut(
      width: sizing.drawing.width,
      height: sizing.drawing.height,
      style: .overlay,
    )

    view.magnification = sizing.zoom

    #expect(view.hasHorizontalScroller, "it has bars \(Self.bars(of: view))")
    #expect(view.hasVerticalScroller, "it has bars \(Self.bars(of: view))")
  }

  @Test(arguments: [NSScroller.Style.legacy, .overlay])
  func `the bars follow a change of the scroll-bar style`(style: NSScroller.Style) {
    // Fits the room: no always-shown bar, both overlay bars.
    let view = CanvasScrollView.laidOut(
      width: 330,
      height: 170,
      style: style == .legacy ? .overlay : .legacy,
    )

    view.scrollerStyle = style
    view.tile()

    let both = style == .overlay
    #expect(view.hasHorizontalScroller == both, "it has bars \(Self.bars(of: view))")
    #expect(view.hasVerticalScroller == both, "it has bars \(Self.bars(of: view))")
  }

  @Test
  func `always-shown bars follow a change of the drawing's size, after the person moved`() {
    let view = CanvasScrollView.laidOut(width: 330, height: 170, style: .legacy)
    NotificationCenter.default.post(
      name: NSScrollView.willStartLiveScrollNotification,
      object: view,
    )
    let before = Self.bars(of: view)

    view.scene = GlideStage.scene(width: 1600, height: 1200)

    #expect(before == "across false, down false")
    #expect(view.hasHorizontalScroller, "it has bars \(Self.bars(of: view))")
    #expect(view.hasVerticalScroller, "it has bars \(Self.bars(of: view))")
  }

  @Test
  func `always-shown bars follow a change of the window's size, after the person moved`() {
    let view = CanvasScrollView.laidOut(width: 330, height: 170, style: .legacy)
    NotificationCenter.default.post(
      name: NSScrollView.willStartLiveScrollNotification,
      object: view,
    )
    let before = Self.bars(of: view)

    view.resize(to: CGSize(width: 300, height: 150))

    #expect(before == "across false, down false")
    #expect(view.hasHorizontalScroller, "it has bars \(Self.bars(of: view))")
    #expect(view.hasVerticalScroller, "it has bars \(Self.bars(of: view))")
  }

  @Test
  func `a drawing fitted exactly to the room gets no always-shown bar from rounding`() {
    // Fitted, the 135 high drawing is 109 high on screen give or take rounding: at 109 / 135
    // it comes to a hair over 109.
    let view = CanvasScrollView.laidOut(
      width: 100,
      height: 135,
      in: CGSize(width: 400, height: 109),
      style: .legacy,
    )

    view.showWhole()

    #expect(abs(view.magnification - 109 / 135) < 0.0001, "it is at \(view.magnification)")
    #expect(!view.hasHorizontalScroller, "it has bars \(Self.bars(of: view))")
    #expect(!view.hasVerticalScroller, "it has bars \(Self.bars(of: view))")
  }
}

import AppKit
import CoreDiagram
import SwiftUI
import Testing
@testable import AppUI
@testable import CanvasView

/// The changes chip in a window's content, hosted in a window that is never shown: at the top
/// middle under the toolbar while the zoom counts changes out of view, saying how many, and
/// asking the zoom to show them when pressed.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct ChangesChipTests {
  /// A hosted window's content over `SelectionStage.placed()` and the zoom its canvas reads.
  @MainActor
  struct Stage {
    let hosted: HostedWindow
    let zoom: CanvasZoom

    /// The system's own buttons in the window's content whose middle is the content's middle
    /// across, in its top 120 points: the chip, as the system draws it in a window never shown,
    /// which keeps its title in a view of its own.
    var chips: [NSButton] {
      let host = hosted.host
      return ChangesChipTests.descendants(of: host).compactMap { view in
        view as? NSButton
      }
      .filter { button in
        let frame = ChangesChipTests.frame(of: button, in: host)
        return abs(frame.midX - host.bounds.midX) < 2 && frame.minY < 120
      }
    }
  }

  private static func hosted() throws -> Stage {
    let live = try LiveDiagram(diagram: SelectionStage.placed(), measurer: MockTextMeasurer())
    let hosted = HostedWindow(DiagramWindowContentStandIn(live: live))
    hosted.layout()
    let canvas = try #require(descendants(of: hosted.host).compactMap { view in
      view as? CanvasScrollView
    }.first)
    return try Stage(hosted: hosted, zoom: #require(canvas.zoom))
  }

  /// The view's frame in the host, in points from its top-left corner.
  static func frame(
    of view: NSView,
    in host: NSView,
  ) -> CGRect {
    let frame = host.convert(view.bounds, from: view)
    return CGRect(
      x: frame.minX,
      y: host.isFlipped ? frame.minY : host.bounds.height - frame.maxY,
      width: frame.width,
      height: frame.height,
    )
  }

  /// Every view under the view, depth first.
  static func descendants(of view: NSView) -> [NSView] {
    view.subviews.flatMap { subview in
      [subview] + descendants(of: subview)
    }
  }

  @Test(arguments: [(1, "1 Change", "Show 1 change"), (3, "3 Changes", "Show 3 changes")])
  func `the chip says how many changes and what pressing it does`(
    count: Int,
    title: String,
    spoken: String,
  ) {
    #expect(ChangesChip.title(count: count) == title)
    #expect(ChangesChip.spokenTitle(count: count) == spoken)
  }

  @Test
  func `with no changes out of view there is no chip`() throws {
    let stage = try Self.hosted()

    #expect(stage.zoom.unseenChanges == 0)
    #expect(stage.chips.isEmpty)
  }

  @Test
  func `changes out of view show the chip at the top middle, under the toolbar`() throws {
    let stage = try Self.hosted()

    stage.zoom.unseenChanges = 3
    stage.hosted.layout()

    let chip = try #require(stage.chips.first)
    let host = stage.hosted.host
    let frame = Self.frame(of: chip, in: host)
    let top = frame.minY
    let toolbarBottom = host.bounds.height - stage.hosted.window.contentLayoutRect.height
    #expect(abs(frame.midX - host.bounds.midX) < 1, "\(frame)")
    #expect(top >= toolbarBottom, "\(top) is above \(toolbarBottom)")
    #expect(top < toolbarBottom + 40, "\(top) is far below \(toolbarBottom)")
  }

  @Test
  func `pressing the chip asks the zoom to show the changes, and it goes`() throws {
    let stage = try Self.hosted()
    stage.zoom.unseenChanges = 3
    stage.hosted.layout()
    let chip = try #require(stage.chips.first)

    chip.performClick(nil)
    stage.hosted.layout()

    #expect(stage.zoom.unseenChanges == 0)
    #expect(stage.chips.isEmpty)
  }
}

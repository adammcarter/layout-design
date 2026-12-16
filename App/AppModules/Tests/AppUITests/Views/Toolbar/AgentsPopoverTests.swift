import AppKit
import CanvasView
import SwiftUI
import Testing
@testable import AppUI

/// The Agents popover is 300 points wide and fits its content: it shows the newest ten lines of
/// Recent Changes and counts the rest; its Follow changes switch reads and sets the window's zoom.
@MainActor
struct AgentsPopoverTests {
  /// The popover for one agent working and no changes, its switch bound to the zoom's following.
  private static func hosted(
    following zoom: CanvasZoom,
    rows: [AgentsSummaryRow] = [AgentsSummaryRow(name: "Claude Code", status: "Idle")],
  ) -> HostedWindow {
    HostedWindow(
      AgentsPopover(
        rows: rows,
        label: "Claude Code is connected",
        changes: [],
        follows: Bindable(zoom).followsChanges,
        show: { _ in },
      ),
    )
  }

  /// Every switch in the view and the views inside it.
  private static func switches(in view: NSView) -> [NSSwitch] {
    view.subviews.flatMap { subview in
      [subview as? NSSwitch].compactMap(\.self) + switches(in: subview)
    }
  }

  /// Lines numbered from the newest, 1, to the oldest.
  private static func lines(_ count: Int) -> [RecentChange] {
    (0 ..< count).map { index in
      RecentChange(id: index + 1, kind: .changed, words: "Changed Box \(index + 1)", item: nil)
    }
  }

  @Test
  func `the popover is about 300 points wide`() {
    #expect(AgentsPopover.width == 300)
  }

  @Test(
    arguments: [
      (0, nil),
      (1, nil),
      (10, nil),
      (11, "1 earlier change"),
      (50, "40 earlier changes"),
    ] as [(Int, String?)],
  )
  func `the newest ten lines show, and the rest are counted in one line`(
    count: Int,
    earlier: String?,
  ) {
    let lines = Self.lines(count)

    #expect(AgentsPopover.shown(lines) == Array(lines.prefix(min(count, 10))))
    #expect(AgentsPopover.earlierWords(among: lines) == earlier)
  }

  @Test(arguments: [false, true])
  func `the switch shows whether the zoom follows changes`(isOn: Bool) throws {
    let zoom = CanvasZoom()
    zoom.followsChanges = isOn

    let hosted = Self.hosted(following: zoom)

    let toggle = try #require(Self.switches(in: hosted.host).first)
    #expect(toggle.state == (isOn ? .on : .off))
  }

  @Test
  func `a click on the switch turns following on`() throws {
    let zoom = CanvasZoom()
    let hosted = Self.hosted(following: zoom)
    let toggle = try #require(Self.switches(in: hosted.host).first)

    toggle.performClick(nil)

    #expect(zoom.followsChanges)
  }

  @Test
  func `the empty popover has no switch`() {
    let hosted = Self.hosted(following: CanvasZoom(), rows: [])

    #expect(Self.switches(in: hosted.host).isEmpty)
  }
}

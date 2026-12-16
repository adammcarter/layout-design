import Testing
@testable import AppUI
@testable import CanvasView

/// The list the zoom pill's percentage opens: the ten stops, a divider, Zoom to Selection,
/// then Zoom to Fit, in Freeform's order.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct ZoomListEntryTests {
  @Test
  func `the list is the ten stops, a divider, Zoom to Selection, then Zoom to Fit`() {
    #expect(ZoomListEntry.all == CanvasZoom.stops.map(ZoomListEntry.stop) + [
      .divider,
      .command(.zoomToSelection),
      .command(.zoomToFit),
    ])
    #expect(ZoomListEntry.all.count == 13)
  }
}

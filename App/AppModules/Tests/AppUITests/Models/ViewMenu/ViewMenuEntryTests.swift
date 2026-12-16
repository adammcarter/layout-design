import Testing
@testable import AppUI

/// The View menu's own entries, which its one command group is built from, in order.
struct ViewMenuEntryTests {
  @Test
  func `the zoom commands come first, then the grid and snapping items in a section`() {
    #expect(ViewMenuEntry.all == [
      .zoom(.zoomIn),
      .zoom(.zoomOut),
      .zoom(.actualSize),
      .zoom(.zoomToSelection),
      .zoom(.zoomToFit),
      .divider(1),
      .grid,
      .snap(.toGrid),
      .snap(.toBoxes),
      .divider(2),
    ])
  }

  @Test
  func `every entry is its own, so the menu shows each one`() {
    #expect(Set(ViewMenuEntry.all).count == ViewMenuEntry.all.count)
  }
}

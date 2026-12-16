import AppKit
import Testing
@testable import AppUI

/// Each kind of change line shows a plain SF Symbol that exists on this Mac.
struct ChangeKindTests {
  @Test(arguments: [
    (ChangeKind.added, "plus"),
    (.removed, "minus"),
    (.changed, "pencil"),
    (.connected, "arrow.right"),
    (.summary, "square.grid.2x2"),
  ])
  func `each kind has its own symbol`(
    kind: ChangeKind,
    symbol: String,
  ) {
    #expect(kind.symbolName == symbol)
  }

  @Test(arguments: ChangeKind.allCases)
  func `each kind's symbol is one the system has`(kind: ChangeKind) {
    #expect(NSImage(systemSymbolName: kind.symbolName, accessibilityDescription: nil) != nil)
  }
}

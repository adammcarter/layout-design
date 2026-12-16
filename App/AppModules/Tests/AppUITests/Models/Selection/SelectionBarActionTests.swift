import Testing
@testable import AppUI

/// The selection bar's controls.
struct SelectionBarActionTests {
  @Test
  func `after the two menus come Add a note, Connect and Delete`() {
    #expect(SelectionBarAction.buttons == [.addNote, .connect, .delete])
  }

  @Test
  func `every control has its tooltip`() {
    #expect(SelectionBarAction.kind(.service).help == "Kind")
    #expect(SelectionBarAction.kind(.diamond).help == "Kind")
    #expect(SelectionBarAction.status(nil).help == "Status")
    #expect(SelectionBarAction.status(.new).help == "Status")
    #expect(SelectionBarAction.buttons.map(\.help) == ["Add a note", "Connect", "Delete"])
  }

  @Test
  func `the buttons and the Status menu show the skeleton's symbols`() {
    #expect(SelectionBarAction.buttons.map(\.symbolName) == [
      "note.text.badge.plus",
      InsertItem.connect.symbolName,
      "trash",
    ])
    #expect(SelectionBarAction.statusSymbol == "circle.lefthalf.filled")
  }
}

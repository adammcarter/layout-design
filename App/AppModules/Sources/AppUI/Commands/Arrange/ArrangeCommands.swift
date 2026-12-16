import CanvasView
import SwiftUI

/// The Arrange menu, a menu of the app's own after Insert: Bring to Front and Send to Back,
/// Align and Distribute, Tidy Up, Group and Ungroup (`ArrangeMenuEntry.all`). Each item acts on
/// the front window's selection, holding its canvas where it is first, and is dimmed when no
/// diagram is in front or it would change nothing (`ArrangeItem.isEnabled(in:)`). It leaves the
/// system's own menus and their groups alone.
struct ArrangeCommands: Commands {
  @FocusedValue(LiveDiagram.self)
  private var live

  @FocusedValue(CanvasZoom.self)
  private var zoom

  var body: some Commands {
    CommandMenu("Arrange") {
      ForEach(Array(ArrangeMenuEntry.all.enumerated()), id: \.offset) { _, entry in
        switch entry {
        case let .submenu(title, entries):
          Menu(title) {
            ForEach(Array(entries.enumerated()), id: \.offset) { _, inner in
              leaf(inner)
            }
          }
        case .item, .divider:
          leaf(entry)
        }
      }
    }
  }

  /// An item's button, or a divider; nothing for a submenu inside a submenu.
  @ViewBuilder
  private func leaf(_ entry: ArrangeMenuEntry) -> some View {
    switch entry {
    case let .item(item):
      button(for: item)
    case .divider:
      Divider()
    case .submenu:
      EmptyView()
    }
  }

  /// The item's button: its title, its shortcut, and dimmed unless it can be chosen.
  private func button(for item: ArrangeItem) -> some View {
    Button(item.title) {
      if let live {
        item.perform(in: live, zoom: zoom)
      }
    }
    .keyboardShortcut(item.shortcut)
    .disabled(!item.isEnabled(in: live))
  }
}

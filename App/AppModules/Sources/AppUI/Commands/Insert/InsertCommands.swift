import CanvasView
import SwiftUI

/// The Insert menu, a menu of the app's own: Choose Kind… and a box of each kind, a plain shape,
/// a text, a note, and Connect. Each item acts on the front window's diagram, around the middle
/// of what its canvas shows, and is dimmed when no diagram is in front or it cannot be chosen
/// (`InsertItem.isEnabled(in:)`); Choose Kind… opens the front window's "Add a Box" popover.
/// It leaves the system's own menus and their groups alone.
struct InsertCommands: Commands {
  @FocusedValue(LiveDiagram.self)
  private var live

  @FocusedValue(CanvasZoom.self)
  private var zoom

  @FocusedValue(AddBoxPopover.self)
  private var addBox

  var body: some Commands {
    CommandMenu("Insert") {
      Menu("Box") {
        ForEach(BoxMenuEntry.all, id: \.self) { entry in
          switch entry {
          case .chooseKind:
            chooseKindButton
            Divider()
          case let .kind(item):
            button(for: item)
          }
        }
      }

      Menu {
        ForEach(InsertItem.shapes, id: \.self) { item in
          button(for: item)
        }
      } label: {
        Label("Shape", systemImage: InsertItem.shapeMenuSymbol)
      }

      button(for: .text)
      button(for: .note)
      button(for: .connect)
    }
  }

  /// Choose Kind…: opens the front window's "Add a Box" popover; dimmed when there is none or
  /// nothing can be inserted.
  private var chooseKindButton: some View {
    Button(BoxMenuEntry.chooseKind.title) {
      addBox?.open(for: live)
    }
    .keyboardShortcut(BoxMenuEntry.chooseKind.shortcut)
    .disabled(addBox == nil || !BoxMenuEntry.chooseKind.isEnabled(in: live))
  }

  /// The item's button: its title and symbol, its shortcut, and dimmed unless it can be chosen.
  private func button(for item: InsertItem) -> some View {
    Button {
      if let live {
        item.perform(in: live, zoom: zoom)
      }
    } label: {
      if let symbol = item.symbolName {
        Label(item.title, systemImage: symbol)
      } else {
        Text(item.title)
      }
    }
    .keyboardShortcut(item.shortcut)
    .disabled(!item.isEnabled(in: live))
  }
}

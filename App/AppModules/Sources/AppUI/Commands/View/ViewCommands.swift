import CanvasView
import SwiftUI

/// The View menu's own items, in one group before the system's (`ViewMenuEntry.all`): the zoom
/// commands, which act on the canvas of the front window and are dimmed when no diagram is open
/// (Zoom to Selection also when nothing is selected in it), then the grid item and the snapping
/// items for the app's canvas settings, the snapping ones checkmark toggles. One group keeps them
/// in this order; groups of their own would not.
struct ViewCommands: Commands {
  let preferences: CanvasPreferences

  @FocusedValue(CanvasZoom.self)
  private var zoom

  @FocusedValue(LiveDiagram.self)
  private var live

  var body: some Commands {
    CommandGroup(before: .toolbar) {
      let selection = live?.scene.selectionBounds
      ForEach(ViewMenuEntry.all, id: \.self) { entry in
        switch entry {
        case let .zoom(command):
          Button(command.title) {
            command.perform(on: zoom, selection: selection)
          }
          .keyboardShortcut(command.shortcut)
          .disabled(!command.isEnabled(zoom: zoom, selection: selection))
        case .grid:
          GridMenuItem(preference: preferences)
        case let .snap(command):
          SnapMenuItem(command: command, preferences: preferences)
        case .divider:
          Divider()
        }
      }
    }
  }
}

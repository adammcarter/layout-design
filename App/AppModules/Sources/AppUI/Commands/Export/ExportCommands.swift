import SwiftUI

/// The File menu's picture command, in the section of the system's Share menu and straight
/// after it, the one place the system's save group lets a command join that section: Export as
/// PNG…, which opens the system's save panel on the front window. It is dimmed when no document
/// window is in front or its diagram has nothing in it (`ExportCommand.isEnabled(in:)`). It
/// leaves the system's own groups, its Share menu among them, alone.
struct ExportCommands: Commands {
  @FocusedValue(LiveDiagram.self)
  private var live

  @FocusedValue(PictureExporter.self)
  private var exporter

  var body: some Commands {
    CommandGroup(after: .saveItem) {
      Button(ExportCommand.exportPNG.title) {
        exporter?.isShowing = true
      }
      .disabled(exporter == nil || !ExportCommand.exportPNG.isEnabled(in: live))
    }
  }
}

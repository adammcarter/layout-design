import SwiftUI

/// The View menu's grid item as a view, so its title follows the app's grid setting as it changes
/// (`GridCommand`).
struct GridMenuItem: View {
  let preference: CanvasPreferences

  var body: some View {
    let command = GridCommand(preference: preference)
    Button(command.title) {
      command.perform()
    }
    .keyboardShortcut(GridCommand.shortcut)
    .disabled(!command.isEnabled)
  }
}

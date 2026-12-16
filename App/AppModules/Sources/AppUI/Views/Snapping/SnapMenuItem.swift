import SwiftUI

/// One of the View menu's snapping items as a view, a toggle the menu shows with a checkmark while
/// its setting is on, so it follows the app's setting as it changes (`SnapCommand`).
struct SnapMenuItem: View {
  let command: SnapCommand
  let preferences: CanvasPreferences

  var body: some View {
    Toggle(
      command.title,
      isOn: Binding {
        command.isOn(in: preferences)
      } set: { isOn in
        command.set(isOn, in: preferences)
      },
    )
    .disabled(!SnapCommand.isEnabled(with: preferences))
  }
}

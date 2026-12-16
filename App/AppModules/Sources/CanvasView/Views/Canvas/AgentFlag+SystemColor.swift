import AppKit
import CanvasRender

extension AgentFlag.Color {
  /// The system colour of the colour's name, which follows light and dark.
  var systemColor: NSColor {
    switch self {
    case .purple:
      .systemPurple
    case .orange:
      .systemOrange
    case .pink:
      .systemPink
    case .green:
      .systemGreen
    case .teal:
      .systemTeal
    }
  }
}

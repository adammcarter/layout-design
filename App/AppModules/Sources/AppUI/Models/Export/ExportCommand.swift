/// The File menu's picture command. It acts on the front window's diagram, and is dimmed when no
/// document window is in front or its diagram has nothing in it.
enum ExportCommand: Hashable, Sendable {
  /// Saves the picture where the person picks, through the system's save panel.
  case exportPNG

  /// The File menu's picture commands, in order.
  static let fileMenu: [Self] = [.exportPNG]

  /// The command's title in a menu.
  var title: String {
    switch self {
    case .exportPNG: "Export as PNG…"
    }
  }

  /// Whether the command can be chosen for the front window's diagram, none when no document
  /// window is in front.
  @MainActor
  func isEnabled(in live: LiveDiagram?) -> Bool {
    guard let live else {
      return false
    }

    return PictureExport.hasContent(live.diagram)
  }
}

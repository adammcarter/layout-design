import AgentPresence
import SwiftUI

/// The document windows: each diagram file the person opens or makes new, read, written and
/// autosaved by the system's document, with the zoom commands in the View menu, the Insert menu
/// and the Arrange menu. The Edit menu is the system's own, answered by whichever view has the
/// keyboard focus. File > New makes an empty, untitled diagram; File > Export as PNG… saves a
/// picture of the front window's diagram. The scene keeps the app's one
/// list of connected agents, heard over the Mac's distributed notifications, started with the
/// first window and given to every window with its file. The View menu's Show Grid shows or hides
/// the dotted grid in every window at once, and Snap to Grid and Snap to Boxes turn each kind of
/// snapping on or off for every window's next drag, settings kept in the system's defaults.
public struct DiagramViewerScene: Scene {
  @State
  private var agents = ConnectedAgents(listener: DistributedPresenceChannel())

  /// Whether every window's canvas shows the dotted grid and what a drag snaps to, kept in the
  /// system's defaults.
  @State
  private var preferences = CanvasPreferences(defaults: .standard)

  public var body: some Scene {
    DocumentGroup {
      DiagramDocument()
    } editor: { file in
      DiagramWindow(
        document: file.document,
        isEditable: file.isEditable,
        fileURL: file.fileURL,
        preferences: preferences,
      )
      .environment(\.connectedAgents, agents)
      .environment(\.canvasPreferences, preferences)
      .task {
        agents.start()
      }
    }
    .commands {
      ViewCommands(preferences: preferences)
      InsertCommands()
      ArrangeCommands()
      ExportCommands()
    }
  }

  /// Creates the document windows.
  public init() {}
}

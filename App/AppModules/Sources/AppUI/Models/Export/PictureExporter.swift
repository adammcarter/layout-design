import Observation

/// Whether a window's save panel for its picture is showing: the one piece of window state
/// File ▸ Export as PNG… sets for the front window, and the panel clears when it closes. Never
/// saved.
@MainActor
@Observable
final class PictureExporter {
  /// Whether the save panel is showing.
  var isShowing = false
}

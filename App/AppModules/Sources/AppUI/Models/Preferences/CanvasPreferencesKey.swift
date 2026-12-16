import SwiftUI

/// Where a window finds the app's canvas settings: none unless the scene gives them.
struct CanvasPreferencesKey: EnvironmentKey {
  static let defaultValue: CanvasPreferences? = nil
}

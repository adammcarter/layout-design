import SwiftUI

/// The app's canvas settings, given to every window by the scene.
extension EnvironmentValues {
  var canvasPreferences: CanvasPreferences? {
    get {
      self[CanvasPreferencesKey.self]
    }
    set {
      self[CanvasPreferencesKey.self] = newValue
    }
  }
}

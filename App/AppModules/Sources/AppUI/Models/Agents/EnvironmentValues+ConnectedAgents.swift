import SwiftUI

/// The app's list of connected agents, given to every window by the scene.
extension EnvironmentValues {
  var connectedAgents: ConnectedAgents? {
    get {
      self[ConnectedAgentsKey.self]
    }
    set {
      self[ConnectedAgentsKey.self] = newValue
    }
  }
}

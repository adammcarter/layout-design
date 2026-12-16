import SwiftUI

/// Where a window finds the app's list of connected agents: none unless the scene gives it.
struct ConnectedAgentsKey: EnvironmentKey {
  static let defaultValue: ConnectedAgents? = nil
}

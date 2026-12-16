import CoreBehaviour
import Foundation
import Observation

/// The canvas's settings for the whole app, every window at once: whether the dotted grid shows,
/// and whether a drag snaps to the grid and to other boxes. Each is on until the person turns it
/// off, and kept in the defaults it is given, the system's own in the app; never in a diagram.
@MainActor
@Observable
final class CanvasPreferences {
  /// The name whether the grid shows is kept under in the defaults.
  static let showsGridKey = "ShowsGrid"

  /// The name whether a drag snaps to the grid is kept under in the defaults.
  static let snapsToGridKey = "SnapsToGrid"

  /// The name whether a drag snaps to other boxes is kept under in the defaults.
  static let snapsToBoxesKey = "SnapsToBoxes"

  @ObservationIgnored
  private let defaults: UserDefaults

  /// Whether the grid shows; each change is kept in the defaults at once.
  var showsGrid: Bool {
    didSet {
      defaults.set(showsGrid, forKey: Self.showsGridKey)
    }
  }

  /// Whether a drag puts the top-left corner of what it moves on the grid; each change is kept in
  /// the defaults at once.
  var snapsToGrid: Bool {
    didSet {
      defaults.set(snapsToGrid, forKey: Self.snapsToGridKey)
    }
  }

  /// Whether a drag clicks into line with other boxes' edges and middles; each change is kept in
  /// the defaults at once.
  var snapsToBoxes: Bool {
    didSet {
      defaults.set(snapsToBoxes, forKey: Self.snapsToBoxesKey)
    }
  }

  /// The grid the canvases show: the standard one while the grid shows, none otherwise.
  var grid: CanvasGrid? {
    showsGrid ? .standard : nil
  }

  /// What a drag snaps to under these settings.
  var snapRules: SnapRules {
    SnapRules(snapsToBoxes: snapsToBoxes, grid: snapsToGrid ? .standard : nil)
  }

  /// The settings as the defaults keep them, each on when they keep none.
  init(defaults: UserDefaults) {
    self.defaults = defaults
    showsGrid = defaults.object(forKey: Self.showsGridKey) as? Bool ?? true
    snapsToGrid = defaults.object(forKey: Self.snapsToGridKey) as? Bool ?? true
    snapsToBoxes = defaults.object(forKey: Self.snapsToBoxesKey) as? Bool ?? true
  }
}

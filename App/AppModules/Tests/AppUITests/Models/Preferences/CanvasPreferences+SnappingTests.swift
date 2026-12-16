import CoreBehaviour
import Foundation
import Testing
@testable import AppUI

/// The app's snapping settings: both on until turned off, each kept in the defaults it is given
/// under its own name, never in the system's own during a test.
@MainActor
struct CanvasPreferencesSnappingTests {
  /// One of the two snapping settings.
  enum Setting: CaseIterable, CustomTestStringConvertible {
    case grid
    case boxes

    var key: String {
      switch self {
      case .grid: "SnapsToGrid"
      case .boxes: "SnapsToBoxes"
      }
    }

    var testDescription: String {
      key
    }

    @MainActor
    func isOn(in preferences: CanvasPreferences) -> Bool {
      switch self {
      case .grid: preferences.snapsToGrid
      case .boxes: preferences.snapsToBoxes
      }
    }

    @MainActor
    func set(
      _ isOn: Bool,
      in preferences: CanvasPreferences,
    ) {
      switch self {
      case .grid: preferences.snapsToGrid = isOn
      case .boxes: preferences.snapsToBoxes = isOn
      }
    }
  }

  /// Runs the body with defaults of its own, empty, removed again after it.
  private static func withDefaults(_ body: (UserDefaults) throws -> Void) throws {
    let name = "CanvasPreferencesSnappingTests.\(UUID().uuidString)"
    let defaults = try #require(UserDefaults(suiteName: name))
    defer {
      defaults.removePersistentDomain(forName: name)
    }

    try body(defaults)
  }

  @Test
  func `a drag snaps to the grid and to boxes until the person turns them off`() throws {
    try Self.withDefaults { defaults in
      let preferences = CanvasPreferences(defaults: defaults)

      #expect(preferences.snapsToGrid)
      #expect(preferences.snapsToBoxes)
      #expect(preferences.snapRules == SnapRules(snapsToBoxes: true, grid: .standard))
    }
  }

  @Test(arguments: Setting.allCases)
  func `turning one off is kept under its own name, read back on the next launch`(
    setting: Setting,
  ) throws {
    try Self.withDefaults { defaults in
      let preferences = CanvasPreferences(defaults: defaults)

      setting.set(false, in: preferences)

      #expect(defaults.object(forKey: setting.key) as? Bool == false)
      let next = CanvasPreferences(defaults: defaults)
      #expect(!setting.isOn(in: next))
      for other in Setting.allCases where other != setting {
        #expect(other.isOn(in: next))
      }
      #expect(next.showsGrid)
    }
  }

  @Test(arguments: [false, true], [false, true])
  func `the rules a drag takes follow both settings, whether the grid shows or not`(
    snapsToGrid: Bool,
    snapsToBoxes: Bool,
  ) throws {
    try Self.withDefaults { defaults in
      let preferences = CanvasPreferences(defaults: defaults)
      preferences.showsGrid = false

      preferences.snapsToGrid = snapsToGrid
      preferences.snapsToBoxes = snapsToBoxes

      #expect(preferences.snapRules == SnapRules(
        snapsToBoxes: snapsToBoxes,
        grid: snapsToGrid ? .standard : nil,
      ))
    }
  }

  @Test(arguments: Setting.allCases)
  func `turning one on again is kept too`(setting: Setting) throws {
    try Self.withDefaults { defaults in
      let preferences = CanvasPreferences(defaults: defaults)
      setting.set(false, in: preferences)

      setting.set(true, in: preferences)

      #expect(setting.isOn(in: CanvasPreferences(defaults: defaults)))
    }
  }

  @Test
  func `the system's own defaults are never touched`() throws {
    let before = Setting.allCases.map { setting in
      UserDefaults.standard.object(forKey: setting.key) as? Bool
    }

    try Self.withDefaults { defaults in
      let preferences = CanvasPreferences(defaults: defaults)
      for setting in Setting.allCases {
        setting.set(false, in: preferences)
        setting.set(true, in: preferences)
      }
    }

    let after = Setting.allCases.map { setting in
      UserDefaults.standard.object(forKey: setting.key) as? Bool
    }
    #expect(after == before)
  }
}

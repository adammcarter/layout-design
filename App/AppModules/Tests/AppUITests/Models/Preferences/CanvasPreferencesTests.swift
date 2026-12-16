import CoreBehaviour
import Foundation
import Testing
@testable import AppUI

/// The app's grid setting: on until hidden, kept in the defaults it is given, never in the
/// system's own during a test.
@MainActor
struct CanvasPreferencesTests {
  /// Runs the body with defaults of its own, empty, removed again after it.
  private static func withDefaults(_ body: (UserDefaults) throws -> Void) throws {
    let name = "CanvasPreferencesTests.\(UUID().uuidString)"
    let defaults = try #require(UserDefaults(suiteName: name))
    defer {
      defaults.removePersistentDomain(forName: name)
    }

    try body(defaults)
  }

  @Test
  func `the grid shows until the person hides it`() throws {
    try Self.withDefaults { defaults in
      let preference = CanvasPreferences(defaults: defaults)

      #expect(preference.showsGrid)
      #expect(preference.grid == .standard)
    }
  }

  @Test
  func `hiding the grid is kept in the defaults and read back on the next launch`() throws {
    try Self.withDefaults { defaults in
      let preference = CanvasPreferences(defaults: defaults)

      preference.showsGrid = false

      #expect(defaults.object(forKey: CanvasPreferences.showsGridKey) as? Bool == false)
      let next = CanvasPreferences(defaults: defaults)
      #expect(!next.showsGrid)
      #expect(next.grid == nil)
    }
  }

  @Test
  func `showing it again is kept too`() throws {
    try Self.withDefaults { defaults in
      let preference = CanvasPreferences(defaults: defaults)
      preference.showsGrid = false

      preference.showsGrid = true

      #expect(CanvasPreferences(defaults: defaults).showsGrid)
    }
  }

  @Test
  func `the system's own defaults are never touched`() throws {
    let before = UserDefaults.standard.object(forKey: CanvasPreferences.showsGridKey) as? Bool

    try Self.withDefaults { defaults in
      let preference = CanvasPreferences(defaults: defaults)
      preference.showsGrid.toggle()
      preference.showsGrid.toggle()
    }

    #expect(UserDefaults.standard.object(forKey: CanvasPreferences.showsGridKey) as? Bool == before)
  }
}

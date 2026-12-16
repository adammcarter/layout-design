import Foundation
import Testing
@testable import AppUI

/// The View menu's snapping items: their titles, that each shows and changes its own setting, and
/// that they are dimmed only with no settings.
@MainActor
struct SnapCommandTests {
  /// Runs the body with settings over defaults of their own, removed again after it.
  private static func withPreferences(_ body: (CanvasPreferences) throws -> Void) throws {
    let name = "SnapCommandTests.\(UUID().uuidString)"
    let defaults = try #require(UserDefaults(suiteName: name))
    defer {
      defaults.removePersistentDomain(forName: name)
    }

    try body(CanvasPreferences(defaults: defaults))
  }

  @Test
  func `the items read Snap to Grid, then Snap to Boxes`() {
    #expect(SnapCommand.allCases.map(\.title) == ["Snap to Grid", "Snap to Boxes"])
  }

  @Test
  func `each item is checked while its own setting is on`() throws {
    try Self.withPreferences { preferences in
      preferences.snapsToGrid = false

      #expect(!SnapCommand.toGrid.isOn(in: preferences))
      #expect(SnapCommand.toBoxes.isOn(in: preferences))

      preferences.snapsToGrid = true
      preferences.snapsToBoxes = false

      #expect(SnapCommand.toGrid.isOn(in: preferences))
      #expect(!SnapCommand.toBoxes.isOn(in: preferences))
    }
  }

  @Test(arguments: SnapCommand.allCases)
  func `choosing an item turns its own setting off and on, and no other`(
    command: SnapCommand,
  ) throws {
    try Self.withPreferences { preferences in
      command.set(false, in: preferences)

      #expect(preferences.snapsToGrid == (command != .toGrid))
      #expect(preferences.snapsToBoxes == (command != .toBoxes))
      #expect(preferences.showsGrid)

      command.set(true, in: preferences)

      #expect(preferences.snapsToGrid)
      #expect(preferences.snapsToBoxes)
    }
  }

  @Test
  func `the items can be chosen with settings, and are dimmed and unchecked with none`() throws {
    try Self.withPreferences { preferences in
      #expect(SnapCommand.isEnabled(with: preferences))
    }
    #expect(!SnapCommand.isEnabled(with: nil))
    for command in SnapCommand.allCases {
      #expect(!command.isOn(in: nil))
    }
  }
}

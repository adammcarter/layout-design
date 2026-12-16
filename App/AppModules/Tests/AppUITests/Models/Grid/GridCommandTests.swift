import Foundation
import SwiftUI
import Testing
@testable import AppUI

/// The View menu's grid item: its changeable title, its shortcut, that the shortcut clashes with
/// no other, and that choosing it flips the app's setting.
@MainActor
struct GridCommandTests {
  /// Runs the body with a setting over defaults of its own, removed again after it.
  private static func withPreference(_ body: (CanvasPreferences) throws -> Void) throws {
    let name = "GridCommandTests.\(UUID().uuidString)"
    let defaults = try #require(UserDefaults(suiteName: name))
    defer {
      defaults.removePersistentDomain(forName: name)
    }

    try body(CanvasPreferences(defaults: defaults))
  }

  @Test(arguments: [(true, "Hide Grid"), (false, "Show Grid")])
  func `the title names what choosing it does`(
    showsGrid: Bool,
    title: String,
  ) throws {
    try Self.withPreference { preference in
      preference.showsGrid = showsGrid

      #expect(GridCommand(preference: preference).title == title)
      #expect(GridCommand(preference: preference).isEnabled)
    }
  }

  @Test
  func `with no setting the item reads Show Grid and is dimmed`() {
    #expect(GridCommand(preference: nil).title == "Show Grid")
    #expect(!GridCommand(preference: nil).isEnabled)
  }

  @Test
  func `choosing it hides a grid that shows, and shows it again`() throws {
    try Self.withPreference { preference in
      GridCommand(preference: preference).perform()
      #expect(!preference.showsGrid)

      GridCommand(preference: preference).perform()
      #expect(preference.showsGrid)
    }
  }

  @Test
  func `its shortcut is Command-' and clashes with no other item's`() {
    let others = ZoomCommand.viewMenu.compactMap(\.shortcut)
      + InsertItem.all.compactMap(\.shortcut)
      + BoxMenuEntry.all.compactMap(\.shortcut)
      + ArrangeItem.all.compactMap(\.shortcut)
      + [
        KeyboardShortcut("z", modifiers: .command),
        KeyboardShortcut("z", modifiers: [.command, .shift]),
        KeyboardShortcut("x", modifiers: .command),
        KeyboardShortcut("c", modifiers: .command),
        KeyboardShortcut("v", modifiers: .command),
        KeyboardShortcut("v", modifiers: [.command, .option, .shift]),
        KeyboardShortcut("a", modifiers: .command),
        KeyboardShortcut("f", modifiers: .command),
      ]

    #expect(GridCommand.shortcut == KeyboardShortcut("'", modifiers: .command))
    #expect(!others.contains(GridCommand.shortcut))
  }
}

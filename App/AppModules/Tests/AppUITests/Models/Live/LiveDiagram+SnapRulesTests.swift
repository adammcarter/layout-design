import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Foundation
import Testing
@testable import AppUI

/// A window's drags snap as the app's settings say when each drag begins.
@MainActor
struct LiveDiagramSnapRulesTests {
  /// Runs the body with settings over defaults of their own, removed again after it.
  private static func withPreferences(_ body: (CanvasPreferences) throws -> Void) throws {
    let name = "LiveDiagramSnapRulesTests.\(UUID().uuidString)"
    let defaults = try #require(UserDefaults(suiteName: name))
    defer {
      defaults.removePersistentDomain(forName: name)
    }

    try body(CanvasPreferences(defaults: defaults))
  }

  /// A window over `DropStage`'s placed row, with the settings.
  private static func live(_ preferences: CanvasPreferences) throws -> LiveDiagram {
    try LiveDiagram(
      diagram: DropStage.diagram(placed: true),
      measurer: MockTextMeasurer(),
      preferences: preferences,
    )
  }

  @Test(arguments: [(true, Point(x: 40, y: 60)), (false, Point(x: 37, y: 51))])
  func `with box snapping off, a drag lands on the grid while it snaps there, else at the pointer`(
    snapsToGrid: Bool,
    landing: Point,
  ) throws {
    try Self.withPreferences { preferences in
      preferences.snapsToBoxes = false
      preferences.snapsToGrid = snapsToGrid
      let live = try Self.live(preferences)

      _ = try DropStage.drag("a", by: Point(x: 37, y: 51), in: live)

      #expect(DropStage.frames(in: live.scene)["a"]?.origin == landing)
      #expect(live.scene.guides.isEmpty)
    }
  }

  @Test
  func `with both on, a box line within reach wins and the grid takes the other axis`() throws {
    try Self.withPreferences { preferences in
      let live = try Self.live(preferences)

      // The right of `a` comes 4 past the left of `b`, at 200; down, 51 lands on 60.
      _ = try DropStage.drag("a", by: Point(x: 104, y: 51), in: live)

      #expect(DropStage.frames(in: live.scene)["a"]?.origin == Point(x: 100, y: 60))
      #expect(live.scene.guides.count == 1)
    }
  }

  @Test
  func `a setting changed during a drag applies from the next drag`() throws {
    try Self.withPreferences { preferences in
      preferences.snapsToBoxes = false
      let live = try Self.live(preferences)
      let start = try DropStage.middle(of: "a", in: live)
      live.pointer(.pressed(point: start, slop: 3, extending: false))

      preferences.snapsToGrid = false
      live.pointer(.moved(to: DropStage.moved(start, by: 37, 51)))
      let during = DropStage.frames(in: live.scene)["a"]?.origin
      live.pointer(.released(point: DropStage.moved(start, by: 37, 51)))
      _ = try DropStage.drag("a", by: Point(x: 37, y: 51), in: live)

      #expect(during == Point(x: 40, y: 60))
      #expect(DropStage.frames(in: live.scene)["a"]?.origin == Point(x: 37, y: 51))
    }
  }
}

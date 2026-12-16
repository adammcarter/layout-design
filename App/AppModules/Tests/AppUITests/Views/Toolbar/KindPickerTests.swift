import CanvasRender
import CorePresets
import SwiftUI
import Testing
@testable import AppUI

/// The grid inside the "Add a Box" popover: the eight kinds in two rows of four, each with the
/// menu's title and symbol, tinted as the canvas draws its icon.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct KindPickerTests {
  @Test
  func `the grid is the eight kinds in the skeleton's order, two rows of four`() {
    #expect(KindPicker.rows == [
      [.box(.person), .box(.client), .box(.service), .box(.datastore)],
      [.box(.queue), .box(.external), .box(.component), .box(.group)],
    ])
    #expect(KindPicker.rows.flatMap(\.self) == InsertItem.boxes)
  }

  @Test
  func `each cell reads its name and symbol from the menu's table`() {
    let titles = KindPicker.rows.flatMap(\.self).map(\.title)
    #expect(titles == [
      "Person",
      "Client",
      "Service",
      "Datastore",
      "Queue",
      "External",
      "Component",
      "Group",
    ])
    let symbols = KindPicker.rows.flatMap(\.self).compactMap(\.symbolName)
    #expect(symbols == InsertItem.boxes.compactMap(\.symbolName))
    #expect(symbols.count == 8)
  }

  @Test(arguments: [ColorScheme.light, .dark])
  func `a kind is tinted as its icon is drawn, and a group in the secondary colour`(
    scheme: ColorScheme,
  ) throws {
    let appearance: CanvasAppearance = scheme == .dark ? .dark : .light
    for item in InsertItem.boxes where item != .box(.group) {
      let drawn = try #require(item.iconColor(in: appearance))
      #expect(KindPicker.tint(for: item, in: scheme) == Color(cgColor: drawn), "\(item)")
    }
    #expect(KindPicker.tint(for: .box(.group), in: scheme) == Color.secondary)
  }
}

import CanvasRender
import CanvasView
import CoreDiagram
import CorePresets
import SwiftUI

/// One item of the Insert menu: a box of a kind, a plain shape, a text, a note, or Connect,
/// with its title, symbol and shortcut. The one table the
/// menu is built from, and the window's toolbar (`ToolbarAction`) and the "Add a Box" popover
/// read.
enum InsertItem: Hashable, Sendable {
  /// A box of a kind, the group's frame included, in the Box submenu.
  case box(ShapePreset)

  /// A plain shape, in the Shape submenu.
  case shape(ShapePreset)

  /// A text shape.
  case text

  /// A note.
  case note

  /// An arrow joining the two selected boxes.
  case connect

  /// The Box submenu: the eight kinds, in the skeleton's order.
  static let boxes: [Self] = [
    .box(.person),
    .box(.client),
    .box(.service),
    .box(.datastore),
    .box(.queue),
    .box(.external),
    .box(.component),
    .box(.group),
  ]

  /// The Shape submenu: the four plain shapes.
  static let shapes: [Self] = [
    .shape(.rectangle),
    .shape(.rounded),
    .shape(.ellipse),
    .shape(.diamond),
  ]

  /// Every item, in the menu's order.
  static let all: [Self] = boxes + shapes + [.text, .note, .connect]

  /// The Shape submenu's symbol.
  static let shapeMenuSymbol = "square.on.circle"

  /// The item's title in the menu.
  var title: String {
    switch self {
    case let .box(preset):
      preset.word.prefix(1).uppercased() + preset.word.dropFirst()
    case .shape(.rounded):
      "Rounded Rectangle"
    case let .shape(preset):
      preset.word.prefix(1).uppercased() + preset.word.dropFirst()
    case .text:
      "Text"
    case .note:
      "Note"
    case .connect:
      "Connect"
    }
  }

  /// The SF Symbol shown beside the title: a kind's is the icon its box is drawn with, a group's
  /// a dashed square; a plain shape has none.
  var symbolName: String? {
    switch self {
    case .box(.group):
      "square.dashed"
    case let .box(preset):
      Self.made(preset)?.icon?.symbolName
    case .shape:
      nil
    case .text:
      "textformat"
    case .note:
      "note.text"
    case .connect:
      "point.topleft.down.to.point.bottomright.curvepath"
    }
  }

  /// The item's shortcut: Option-Command 2 to 5 for Rectangle, Text, Note and Connect; none for
  /// the others.
  var shortcut: KeyboardShortcut? {
    let key: KeyEquivalent? = switch self {
    case .shape(.rectangle): "2"
    case .text: "3"
    case .note: "4"
    case .connect: "5"
    case .box, .shape: nil
    }
    return key.map { key in
      KeyboardShortcut(key, modifiers: [.command, .option])
    }
  }

  /// The title a new shape of the preset starts with: a kind's word as the menu spells it,
  /// "Group" for a group, "Text" for a text, and none for a plain shape.
  static func startingTitle(for preset: ShapePreset) -> String {
    switch preset {
    case .person, .client, .service, .datastore, .queue, .external, .component, .group:
      box(preset).title
    case .text:
      text.title
    case .rectangle, .rounded, .ellipse, .diamond:
      ""
    }
  }

  /// Whether the item can be chosen for the window's diagram: never with none; Connect when two
  /// boxes can be joined, every other item when something can be inserted.
  @MainActor
  func isEnabled(in live: LiveDiagram?) -> Bool {
    guard let live else {
      return false
    }

    return self == .connect ? live.canConnect : live.canInsert
  }

  /// Carries the item out on the window's diagram, around the middle of what the zoom's canvas
  /// shows, holding the canvas where it is first. Ignored unless it can be chosen.
  @MainActor
  func perform(
    in live: LiveDiagram,
    zoom: CanvasZoom?,
  ) {
    guard isEnabled(in: live) else {
      return
    }

    zoom?.holdForChange()
    let area = zoom?.visibleArea
    switch self {
    case let .box(preset), let .shape(preset):
      live.insert(preset, visibleArea: area)
    case .text:
      live.insert(.text, visibleArea: area)
    case .note:
      live.insertNote(visibleArea: area)
    case .connect:
      live.connectSelection()
    }
  }

  /// A shape of the preset, to read its look from.
  static func made(_ preset: ShapePreset) -> DiagramShape? {
    (try? ItemIdentifier(validating: "new")).map { standIn in
      preset.makeShape(
        id: standIn,
        title: "",
        subtitle: "",
        detail: "",
        container: nil,
      )
    }
  }
}

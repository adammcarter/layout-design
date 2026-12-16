import CanvasView

/// One button of a document window's toolbar, with its title, symbol and tooltip.
/// Each does exactly what its twin in the Insert or Edit menu does, and is
/// dimmed when that twin is: Box is Insert ▸ Box ▸ Choose Kind…, Shape lists the Shape submenu,
/// Text, Note and Connect are their Insert items, and Undo and Redo the window's history. Agents,
/// after them, shows who is connected to the window's diagram and is never dimmed.
enum ToolbarAction: Hashable, Sendable {
  /// Opens the "Add a Box" popover.
  case box

  /// A menu of the four plain shapes.
  case shape

  /// Inserts a text.
  case text

  /// Inserts a note.
  case note

  /// Joins the two selected boxes.
  case connect

  /// Takes back the last step.
  case undo

  /// Brings back the step taken back last.
  case redo

  /// Shows the agents connected to the window's diagram.
  case agents

  /// The group in the middle of the bar, in the skeleton's order.
  static let adding: [Self] = [.box, .shape, .text, .note, .connect]

  /// The group at the trailing end of the bar.
  static let history: [Self] = [.undo, .redo]

  /// The button after the history at the trailing end of the bar.
  static let presence: [Self] = [.agents]

  /// The button's name, shown under its symbol when the bar shows names, and read out.
  var title: String {
    switch self {
    case .box:
      "Box"
    case .shape:
      "Shape"
    case .text:
      InsertItem.text.title
    case .note:
      InsertItem.note.title
    case .connect:
      InsertItem.connect.title
    case .undo:
      "Undo"
    case .redo:
      "Redo"
    case .agents:
      "Agents"
    }
  }

  /// The button's SF Symbol: Text's, Note's, Connect's and Shape's are the Insert menu's.
  var symbolName: String? {
    switch self {
    case .box:
      "rectangle.badge.plus"
    case .shape:
      InsertItem.shapeMenuSymbol
    case .text:
      InsertItem.text.symbolName
    case .note:
      InsertItem.note.symbolName
    case .connect:
      InsertItem.connect.symbolName
    case .undo:
      "arrow.uturn.backward"
    case .redo:
      "arrow.uturn.forward"
    case .agents:
      "sparkles"
    }
  }

  /// The items of the button's menu: the Shape submenu's for Shape; none for every other
  /// button.
  var menuItems: [InsertItem] {
    self == .shape ? InsertItem.shapes : []
  }

  /// The button's tooltip. Undo's and Redo's name the step as the Edit menu does, "Undo Move",
  /// and are plain "Undo" and "Redo" when dimmed. Agents' says who is connected.
  @MainActor
  func help(
    in live: LiveDiagram?,
    agents: AgentsSummary = AgentsSummary(agents: []),
  ) -> String {
    switch self {
    case .box:
      "Add a box"
    case .shape:
      "Add a shape"
    case .text:
      "Add text"
    case .note:
      "Add a note"
    case .connect:
      "Connect two boxes"
    case .undo:
      Self.naming("Undo", isEnabled(in: live) ? live?.words(for: .undo) : nil)
    case .redo:
      Self.naming("Redo", isEnabled(in: live) ? live?.words(for: .redo) : nil)
    case .agents:
      agents.label
    }
  }

  /// Whether the button can be chosen for the window's diagram: never with none; the add
  /// buttons as their Insert menu twins; Undo and Redo as the history allows and not while
  /// anything is under way or being saved. Agents always.
  @MainActor
  func isEnabled(in live: LiveDiagram?) -> Bool {
    if self == .agents {
      return true
    }

    guard let live else {
      return false
    }

    switch self {
    case .box:
      return BoxMenuEntry.chooseKind.isEnabled(in: live)
    case .shape:
      return menuItems.contains { $0.isEnabled(in: live) }
    case .text:
      return InsertItem.text.isEnabled(in: live)
    case .note:
      return InsertItem.note.isEnabled(in: live)
    case .connect:
      return InsertItem.connect.isEnabled(in: live)
    case .undo:
      return live.canUndo && !live.isBusy
    case .redo:
      return live.canRedo && !live.isBusy
    case .agents:
      return true
    }
  }

  /// Carries the button out on the window's diagram: Box shows or hides the window's popover;
  /// Text, Note and Connect go through their Insert items; Undo and Redo hold the canvas where
  /// it is, as the Edit menu does, and step the history. Shape acts through its menu's items and
  /// Agents through its own popover.
  /// Ignored when it cannot be chosen, Box excepted.
  @MainActor
  func perform(
    in live: LiveDiagram,
    zoom: CanvasZoom?,
    addBox: AddBoxPopover,
  ) {
    switch self {
    case .box:
      addBox.toggle()
    case .shape, .agents:
      return
    case .text:
      InsertItem.text.perform(in: live, zoom: zoom)
    case .note:
      InsertItem.note.perform(in: live, zoom: zoom)
    case .connect:
      InsertItem.connect.perform(in: live, zoom: zoom)
    case .undo:
      guard isEnabled(in: live) else {
        return
      }

      zoom?.holdForChange()
      live.undo()
    case .redo:
      guard isEnabled(in: live) else {
        return
      }

      zoom?.holdForChange()
      live.redo()
    }
  }

  /// The verb followed by the step's words, or the verb alone with none.
  private static func naming(
    _ verb: String,
    _ words: String?,
  ) -> String {
    words.map { words in
      "\(verb) \(words)"
    } ?? verb
  }
}

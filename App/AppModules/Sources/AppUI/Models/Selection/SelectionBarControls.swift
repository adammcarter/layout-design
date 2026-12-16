import CoreDiagram
import CorePresets

/// What the selection bar offers for what is selected: the one table of its controls.
struct SelectionBarControls: Equatable {
  /// The seven kinds a kind box can become: the Insert menu's eight kinds less the group.
  private static let boxKinds: [ShapePreset] = InsertItem.boxes.compactMap { item in
    if case let .box(preset) = item, preset != .group {
      return preset
    }
    return nil
  }

  /// The four plain shapes, as the Insert menu's Shape submenu has them.
  private static let plainShapes: [ShapePreset] = InsertItem.shapes.compactMap { item in
    if case let .shape(preset) = item {
      return preset
    }
    return nil
  }

  /// The controls, in order.
  let items: [SelectionBarItem]

  /// Every status the Status menu offers, None first.
  static let statuses: [BadgePreset?] = [nil] + BadgePreset.allCases.map(Optional.some)

  /// The controls for the selected items of the diagram; none when it has none of them, and none
  /// for figures alone. Kind for exactly one kind box (the seven kinds) or one plain shape (the
  /// four shapes; a shape that remembers no preset is offered them with none ticked); Status when
  /// any shape or arrow is selected, ticking the status they all share; then, after a divider
  /// when there is anything before it, Add a note for exactly one shape or arrow, Connect for
  /// exactly one shape, and Delete. A selected figure counts as an item, so a shape with a figure
  /// is not one shape alone.
  init?(
    selection: Set<ItemIdentifier>,
    in diagram: Diagram,
  ) {
    let shapes = diagram.shapes.filter { shape in
      selection.contains(shape.id)
    }
    let connectors = diagram.connectors.filter { connector in
      selection.contains(connector.id)
    }
    let notes = diagram.notes.filter { note in
      selection.contains(note.id)
    }
    let figures = diagram.figures.filter { figure in
      selection.contains(figure.id)
    }
    let count = shapes.count + connectors.count + notes.count + figures.count
    guard count > figures.count else {
      return nil
    }

    var about: [SelectionBarItem] = []
    if count == 1, let shape = shapes.first, let kind = Self.kindItem(for: shape) {
      about.append(kind)
    }
    let statuses = shapes.map(BadgePreset.init(describing:))
      + connectors.map(BadgePreset.init(describing:))
    if let first = statuses.first {
      let isShared = statuses.allSatisfy { $0 == first }
      about.append(.status(current: isShared ? first : nil, isShared: isShared))
    }
    var actions: [SelectionBarAction] = []
    if count == 1, shapes.count + connectors.count == 1 {
      actions.append(.addNote)
    }
    if count == 1, shapes.count == 1 {
      actions.append(.connect)
    }
    actions.append(.delete)
    items = about + (about.isEmpty ? [] : [.divider]) + actions.map(SelectionBarItem.action)
  }

  /// Whether the bar offers the action now: a kind among the Kind menu's, a status while there
  /// is a Status menu, a button while it is there.
  func offers(_ action: SelectionBarAction) -> Bool {
    items.contains { item in
      switch (item, action) {
      case let (.kind(choices, _), .kind(kind)):
        choices.contains(kind)
      case (.status, .status):
        true
      case let (.action(offered), _):
        offered == action
      default:
        false
      }
    }
  }

  /// The Kind menu for the one shape selected: a kind box's seven kinds or a plain shape's four
  /// shapes, ticking the one it is; none for a group or a text.
  private static func kindItem(for shape: DiagramShape) -> SelectionBarItem? {
    let preset = ShapePreset(describing: shape)
    if let preset, boxKinds.contains(preset) {
      return .kind(choices: boxKinds, current: preset)
    }
    if let preset, plainShapes.contains(preset) {
      return .kind(choices: plainShapes, current: preset)
    }
    guard preset == nil, shape.form != .frame, shape.form != .textOnly else {
      return nil
    }

    return .kind(choices: plainShapes, current: nil)
  }

  /// The symbol the Kind button shows: the current kind's, or a plain rectangle's when the box
  /// is none of them.
  static func kindSymbol(for current: ShapePreset?) -> String {
    symbol(of: current ?? .rectangle)
  }

  /// A kind's name in the Kind menu: the Insert menu's.
  static func title(of kind: ShapePreset) -> String {
    plainShapes.contains(kind) ? InsertItem.shape(kind).title : InsertItem.box(kind).title
  }

  /// A kind's symbol in the Kind menu: a kind's is the icon its box is drawn with, as the Insert
  /// menu shows it; a plain shape's is its outline.
  static func symbol(of kind: ShapePreset) -> String {
    switch kind {
    case .rectangle:
      "rectangle"
    case .rounded:
      "app"
    case .ellipse:
      "oval"
    case .diamond:
      "diamond"
    case .person, .client, .service, .datastore, .queue, .external, .component, .group, .text:
      InsertItem.box(kind).symbolName ?? "rectangle"
    }
  }

  /// A status's name in the Status menu: None, or the preset's word with a capital.
  static func title(of status: BadgePreset?) -> String {
    guard let word = status?.word else {
      return "None"
    }

    return word.prefix(1).uppercased() + word.dropFirst()
  }
}

import CoreDiagram
import CorePresets

/// Finds the item an id names, as the agent wrote the id, so an id that is in no list, or in
/// another list than the tool works on, is refused with a sentence rather than a rule.
enum ItemLookup {
  /// Whether any shape, connector, note or figure has the id.
  static func contains(
    _ identifier: String,
    in diagram: Diagram,
  ) -> Bool {
    sort(of: identifier, in: diagram) != nil
  }

  /// The shape with the id.
  static func shape(
    _ identifier: String,
    in diagram: Diagram,
  ) throws(ItemRefusal) -> DiagramShape {
    guard let shape = diagram.shapes.first(where: { $0.id.rawValue == identifier }) else {
      throw refusal(identifier, in: diagram, wanted: .box)
    }

    return shape
  }

  /// The connector with the id.
  static func connector(
    _ identifier: String,
    in diagram: Diagram,
  ) throws(ItemRefusal) -> DiagramConnector {
    guard let connector = diagram.connectors.first(where: { $0.id.rawValue == identifier }) else {
      throw refusal(identifier, in: diagram, wanted: .arrow)
    }

    return connector
  }

  /// The Mermaid block with the id. A figure in another notation is refused, naming it.
  static func mermaidBlock(
    _ identifier: String,
    in diagram: Diagram,
  ) throws(ItemRefusal) -> DiagramFigure {
    guard let figure = diagram.figures.first(where: { $0.id.rawValue == identifier }) else {
      throw refusal(identifier, in: diagram, wanted: .block)
    }
    guard FigurePreset(describing: figure) == .mermaid else {
      throw .notMermaid(identifier, notation: figure.notation.rawValue)
    }

    return figure
  }

  /// Refuses an id that names a figure, which no arrow or note attaches to.
  static func checkAttachable(
    _ identifier: String,
    in diagram: Diagram,
  ) throws(ItemRefusal) {
    if let sort = sort(of: identifier, in: diagram), sort == .block || sort == .otherFigure {
      throw .notAttachable(identifier, isA: sort)
    }
  }

  /// Refuses any of the ids that a figure already has.
  static func checkFreeOfFigures(
    _ identifiers: [ItemIdentifier],
    in diagram: Diagram,
  ) throws(ItemRefusal) {
    let figures = Set(diagram.figures.map(\.id))
    if let taken = identifiers.first(where: figures.contains) {
      throw .takenByBlock(taken.rawValue)
    }
  }

  private static func sort(
    of identifier: String,
    in diagram: Diagram,
  ) -> ItemRefusal.ItemSort? {
    if diagram.shapes.contains(where: { $0.id.rawValue == identifier }) {
      return .box
    }
    if diagram.connectors.contains(where: { $0.id.rawValue == identifier }) {
      return .arrow
    }
    if diagram.notes.contains(where: { $0.id.rawValue == identifier }) {
      return .note
    }
    if let figure = diagram.figures.first(where: { $0.id.rawValue == identifier }) {
      return FigurePreset(describing: figure) == .mermaid ? .block : .otherFigure
    }

    return nil
  }

  private static func refusal(
    _ identifier: String,
    in diagram: Diagram,
    wanted: ItemRefusal.ItemSort,
  ) -> ItemRefusal {
    guard let sort = sort(of: identifier, in: diagram) else {
      return .notInDiagram([identifier])
    }

    return .wrongSort(identifier, isA: sort, wanted: wanted)
  }
}

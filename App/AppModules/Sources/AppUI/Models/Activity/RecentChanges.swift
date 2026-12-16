import CoreDiagram

/// What changes from outside did to one window's diagram, newest first, as Recent Changes shows
/// it: each change's lines (`ChangeWords`) on top, in the change's own order; a change of more
/// than `mostLinesOfOneChange` lines as one line counting them, which shows nothing; at most
/// `mostKept` lines, the oldest dropping. Kept in memory only, one to a window: never saved,
/// never restored, never on the undo stack.
struct RecentChanges: Equatable, Sendable {
  /// The most lines kept.
  static let mostKept = 50

  /// The most lines one change keeps before it becomes one line.
  static let mostLinesOfOneChange = 8

  /// The lines, newest first.
  private(set) var lines: [RecentChange] = []

  /// How many lines were ever made, the number of the newest.
  private var made = 0

  /// Records the change from the diagram before to the one after.
  mutating func record(
    from before: Diagram,
    to after: Diagram,
  ) {
    record(DiagramDifference(from: before, to: after), from: before, to: after)
  }

  /// Records the change, its difference already worked out, from the diagram before to the one
  /// after. One with nothing a person would notice adds nothing.
  mutating func record(
    _ difference: DiagramDifference,
    from before: Diagram,
    to after: Diagram,
  ) {
    guard difference.isNoticeable else {
      return
    }

    var said = ChangeWords.lines(of: difference, from: before, to: after)
    if said.count > Self.mostLinesOfOneChange {
      said = [ChangeLine(kind: .summary, words: "Changed \(said.count) items", item: nil)]
    }
    let first = made + 1
    made += said.count
    let new = said.enumerated().map { index, line in
      RecentChange(id: first + index, kind: line.kind, words: line.words, item: line.item)
    }
    lines = Array((new + lines).prefix(Self.mostKept))
  }

  /// What a click on a line showing the item shows in the diagram: the boxes at an arrow's ends,
  /// any other item the diagram holds itself, and nothing for an item it no longer holds.
  static func items(
    showing item: ItemIdentifier,
    in diagram: Diagram,
  ) -> Set<ItemIdentifier> {
    if let connector = diagram.connectors.first(where: { $0.id == item }) {
      return [connector.from, connector.to]
    }
    let isHeld = diagram.shapes.contains { $0.id == item }
      || diagram.notes.contains { $0.id == item }
      || diagram.figures.contains { $0.id == item }
    return isHeld ? [item] : []
  }
}

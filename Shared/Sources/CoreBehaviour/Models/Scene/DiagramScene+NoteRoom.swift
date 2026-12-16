import CoreDiagram
import CoreGeometry
import CoreLayout

extension DiagramScene {
  /// The search that finds room for notes among what is drawn. Walls: every shape that holds no
  /// other shape, every connector's label, every badge and every frame's title as drawn. Cards:
  /// every note already laid out. Lines: every connector's line and every laid out note's pin.
  /// Borders: every frame that holds shapes. With `cardsAreWalls`, every note's card is a wall
  /// instead of a card, so a clearance keeps off it too. Every figure's card given is a wall.
  static func noteRoom(
    shapes: [SceneShape],
    connectors: [SceneConnector],
    holders: Set<ItemIdentifier>,
    notes: [SceneNote],
    figureCards: [Rect],
    cardsAreWalls: Bool = false,
  ) -> RoomSearch {
    let padding = ShapeMetrics.frameTitlePadding
    let titles = shapes.flatMap(\.texts).filter { text in
      text.role == .frameTitle
    }.map { text in
      text.frame.insetBy(horizontal: -padding.horizontal, vertical: -padding.vertical)
    }
    let boxes = shapes.filter { shape in
      !holders.contains(shape.id)
    }.map(\.frame)
    let frames = shapes.filter { shape in
      holders.contains(shape.id)
    }.map(\.frame)
    let badges = shapes.compactMap(\.badge?.frame) + connectors.compactMap(\.badge?.frame)
    let pins = notes.compactMap(\.pin).map { pin in
      [pin.start, pin.end]
    }

    let cards = notes.map(\.frame)
    let walls = boxes + connectors.compactMap(\.label?.frame) + badges + titles
      + figureCards
    return RoomSearch(
      walls: cardsAreWalls ? walls + cards : walls,
      cards: cardsAreWalls ? [] : cards,
      lines: connectors.map(\.points) + pins,
      borders: frames,
    )
  }

  /// One request for each note that finds room, in the diagram's order: its card's size, its
  /// item, and as its stack the place of the first such note on the same item.
  static func roomRequests(
    of diagram: Diagram,
    finding: [Int],
    items: [ShapeOutline?],
    lines: [[String]],
    measurer: some TextMeasuring,
  ) -> [RoomRequest] {
    var stacks: [ItemIdentifier?: Int] = [:]
    return finding.compactMap { index in
      guard let item = items[index] else {
        return nil
      }

      let identifier = diagram.notes[index].pinnedTo
      let stack = stacks[identifier] ?? stacks.count
      stacks[identifier] = stack

      return RoomRequest(
        size: SceneNote.cardSize(lineCount: lines[index].count, measurer: measurer),
        anchor: item.frame,
        stack: stack,
      )
    }
  }
}

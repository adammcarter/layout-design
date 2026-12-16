import CoreDiagram
import CoreGeometry
import CoreLayout

extension DiagramScene.ShapeFrames {
  /// Moves the whole block of shapes laid out from the origin down, by one amount, until it
  /// keeps the box gap to every placed figure's card and every placed free note's card, which
  /// never move. While the block comes nearer than the gap to any card, its top goes to the gap
  /// under the lowest such card; a card it has passed stays passed, so this ends within one step
  /// per card. Left and right never change, nor does anything inside the block, and with no
  /// card in the way nothing moves.
  mutating func clearPlacedCards(
    of diagram: Diagram,
    measurer: some TextMeasuring,
  ) {
    let cards = DiagramScene.placedFigureCards(of: diagram)
      + Self.placedFreeNoteCards(of: diagram, measurer: measurer)
    let block = frames.values.reduce(nil as Rect?) { bounds, frame in
      bounds?.union(frame) ?? frame
    }
    guard let block, !cards.isEmpty else {
      return
    }

    var drop = 0.0
    for _ in 0 ... cards.count {
      let moved = Rect(origin: Point(x: block.minX, y: block.minY + drop), size: block.size)
      let near = cards.filter { card in
        Self.gap(between: moved, and: card) < Arrangement.boxGap - Self.give
      }
      guard let lowest = near.map(\.maxY).max() else {
        break
      }

      drop = lowest + Arrangement.boxGap - block.minY
    }
    guard drop != 0 else {
      return
    }

    for shape in diagram.shapes {
      if let frame = frames[shape.id] {
        place(shape, in: Rect(origin: Point(x: frame.minX, y: frame.minY + drop), size: frame.size))
      }
    }
  }

  /// The cards of the notes with a position that are pinned to nothing, in diagram order.
  private static func placedFreeNoteCards(
    of diagram: Diagram,
    measurer: some TextMeasuring,
  ) -> [Rect] {
    diagram.notes.compactMap { note in
      guard note.pinnedTo == nil, let position = note.position else {
        return nil
      }

      let lines = SceneNote.lines(of: note.text, measurer: measurer)
      return Rect(
        origin: position.point,
        size: SceneNote.cardSize(lineCount: lines.count, measurer: measurer),
      )
    }
  }
}

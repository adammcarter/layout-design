import CoreDiagram
import CoreGeometry
import CoreLayout

extension DiagramScene {
  /// What a note can be pinned to: every shape by its frame and form, and every connector
  /// by its label's pill, or by the spot its label would sit on when it has none.
  static func pinTargets(
    of diagram: Diagram,
    in layout: ShapeFrames,
    connectors: [(connector: SceneConnector, labelPoint: Point)],
  ) -> [ItemIdentifier: ShapeOutline] {
    var targets: [ItemIdentifier: ShapeOutline] = [:]
    for shape in diagram.shapes {
      targets[shape.id] = ShapeOutline(form: shape.form, frame: layout.frame(of: shape))
    }
    for (connector, labelPoint) in connectors {
      targets[connector.id] = ShapeOutline(
        form: .rectangle,
        frame: connector.label?.frame ?? Rect(origin: labelPoint, size: .zero),
      )
    }
    return targets
  }

  /// Every note of the diagram laid out, in diagram order. A note with a position sits
  /// there; one pinned to nothing is parked in a row under everything else, the placed figures'
  /// cards included; one pinned to an item with no position finds room beside the item
  /// (`RoomSearch`), covering nothing drawn where it can, a placed figure's card included, with a
  /// lane for its pin among the notes on its item that have no position.
  static func notes(
    of diagram: Diagram,
    pinnedTo targets: [ItemIdentifier: ShapeOutline],
    shapes: [SceneShape],
    connectors: [SceneConnector],
    measurer: some TextMeasuring,
  ) -> [SceneNote] {
    let figureCards = placedFigureCards(of: diagram)
    let lines = diagram.notes.map { note in
      SceneNote.lines(of: note.text, measurer: measurer)
    }
    let items = diagram.notes.map { note in
      note.pinnedTo.flatMap { targets[$0] }
    }
    let finding = diagram.notes.indices.filter { index in
      diagram.notes[index].position == nil && items[index] != nil
    }
    var notes = fixedNotes(
      of: diagram,
      lines: lines,
      items: items,
      under: figureCards.reduce(bounds(of: shapes, connectors, [])) { contents, card in
        contents?.union(card) ?? card
      },
      measurer: measurer,
    )

    let search = noteRoom(
      shapes: shapes,
      connectors: connectors,
      holders: Set(diagram.shapes.compactMap(\.container)),
      notes: notes.compactMap(\.self),
      figureCards: figureCards,
    )
    let requests = roomRequests(
      of: diagram,
      finding: finding,
      items: items,
      lines: lines,
      measurer: measurer,
    )
    let lanes = RoomSearch.lanes(of: requests)
    let origins = search.origins(for: requests)
    for (index, (lane, origin)) in zip(finding, zip(lanes, origins)) {
      notes[index] = SceneNote(
        laying: diagram.notes[index],
        lines: lines[index],
        at: origin,
        pinnedTo: items[index],
        lane: lane,
        measurer: measurer,
      )
    }

    return notes.compactMap(\.self)
  }

  /// The notes that do not find room laid out, the rest left out: one with a position sits
  /// there, and one pinned to nothing is parked in a row under everything else.
  private static func fixedNotes(
    of diagram: Diagram,
    lines: [[String]],
    items: [ShapeOutline?],
    under contents: Rect?,
    measurer: some TextMeasuring,
  ) -> [SceneNote?] {
    var parkingLeft = contents?.minX ?? 0
    let parkingTop = contents.map { contents in
      contents.maxY + ShapeMetrics.parkingDrop
    } ?? 0

    return zip(diagram.notes, zip(lines, items)).map { note, laid in
      let origin: Point
      if let position = note.position {
        origin = position.point
      } else if laid.1 == nil {
        origin = Point(x: parkingLeft, y: parkingTop)
        parkingLeft += SceneNote.cardSize(lineCount: laid.0.count, measurer: measurer).width
          + ShapeMetrics.parkingGap
      } else {
        return nil
      }

      return SceneNote(
        laying: note,
        lines: laid.0,
        at: origin,
        pinnedTo: laid.1,
        measurer: measurer,
      )
    }
  }
}

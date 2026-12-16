import CoreDiagram
import CoreGeometry

public extension CanvasSession {
  /// The batch Tidy Up saves for the stored diagram, drawn as the scene, measuring text with the
  /// measurer: the only command that moves what the person did not move.
  ///
  /// With nothing selected, one move to no place for every shape, note and figure that has a saved
  /// place, sizes untouched, so the scene lays the diagram out exactly as one with no places;
  /// nothing is pinned. Empty when nothing has a saved place.
  ///
  /// With shapes selected, the tidied shapes are the selected ones that no other selected shape
  /// holds and every shape a selected frame holds, at any depth. They are laid out as the scene
  /// lays out a diagram of only them, with no places, each in its container when that is tidied too
  /// and at the top otherwise, and the connectors whose two ends are both tidied; that block then
  /// goes to the first clear spot around where the tidied shapes were drawn, or keeps their bounds'
  /// top-left when none is clear (`TidyPlacement`). Each tidied shape that does not wrap what it
  /// holds is moved there, placed by the layout, not a person; its container does not change, so a
  /// frame that is not tidied wraps it again. A note pinned to a tidied shape, or to a connector
  /// whose two ends are both tidied, takes the place the scene's room search gives it once the
  /// shapes are at their new places, placed by the layout. Everything else is pinned as a drag pins
  /// it (`ItemMoves`). Empty when the selection holds no shape, when the layout cannot lay the
  /// tidied shapes out (a frame among them that holds shapes has a size of its own), and when no
  /// tidied shape and no such note would move.
  ///
  /// Empty whenever the session is not at rest.
  func tidying(
    on scene: DiagramScene,
    of diagram: Diagram,
    measurer: some TextMeasuring,
  ) -> [DiagramEdit] {
    guard isAtRest else {
      return []
    }

    guard !selection.isEmpty else {
      return Self.unplacing(diagram)
    }

    return selectionTidying(on: scene, of: diagram, measurer: measurer)
  }
}

extension CanvasSession {
  /// One move to no place for every shape, note and figure with a saved place.
  private static func unplacing(_ diagram: Diagram) -> [DiagramEdit] {
    let shapes = diagram.shapes.filter { $0.position != nil }.map(\.id)
    let notes = diagram.notes.filter { $0.position != nil }.map(\.id)
    let figures = diagram.figures.filter { $0.position != nil }.map(\.id)
    return (shapes + notes + figures).map { item in
      .move(item, to: nil)
    }
  }

  /// The batch that tidies the selected shapes, as `tidying(on:of:measurer:)` sets out.
  private func selectionTidying(
    on scene: DiagramScene,
    of diagram: Diagram,
    measurer: some TextMeasuring,
  ) -> [DiagramEdit] {
    let tidied = tidiedShapes(of: diagram)
    let origins = Self.origins(in: scene)
    let finding = Set(Self.notes(on: tidied, of: diagram))
    guard
      let targets = Self.targets(
        of: tidied,
        finding: finding,
        in: diagram,
        on: scene,
        measurer: measurer,
      )
    else {
      return []
    }

    var offsets: [ItemIdentifier: Point] = [:]
    for (shape, target) in targets {
      if let origin = origins[shape] {
        offsets[shape] = Point(x: target.x - origin.x, y: target.y - origin.y)
      }
    }
    let moves = ItemMoves(offsets: offsets, origins: origins).edits(on: diagram)
      .compactMap { edit in
        guard case let .move(item, _) = edit else {
          return edit
        }

        if let target = targets[item] {
          return DiagramEdit.move(item, to: DiagramPosition(point: target, isPlacedByPerson: false))
        }
        return finding.contains(item) ? nil : edit
      }
    guard
      let cards = Self.foundCards(of: finding, in: diagram, after: moves, measurer: measurer)
    else {
      return []
    }

    let isMoving = targets.contains { shape, target in
      origins[shape] != target
    } || cards.contains { note, card in
      origins[note] != card
    }
    guard isMoving else {
      return []
    }

    let found = diagram.notes.compactMap { note -> DiagramEdit? in
      cards[note.id].map { card in
        .move(note.id, to: DiagramPosition(point: card, isPlacedByPerson: false))
      }
    }
    return moves + found
  }

  /// The selected shapes that no other selected shape holds, and every shape a selected frame
  /// holds, at any depth.
  private func tidiedShapes(of diagram: Diagram) -> Set<ItemIdentifier> {
    let nesting = ShapeNesting(diagram.shapes)
    let tops = Set(diagram.shapes.map(\.id).filter { shape in
      selection.contains(shape)
        && nesting.holders(of: shape).subtracting([shape]).isDisjoint(with: selection)
    })
    return Set(diagram.shapes.map(\.id).filter { shape in
      !nesting.holders(of: shape).isDisjoint(with: tops)
    })
  }

  /// A diagram of only the tidied shapes, with no places, each in its container when that is
  /// tidied too and at the top otherwise, and the connectors whose two ends are both tidied;
  /// none when it is not one the layout arranges.
  private static func alone(
    _ tidied: Set<ItemIdentifier>,
    in diagram: Diagram,
  ) -> Diagram? {
    let shapes = diagram.shapes.filter { shape in
      tidied.contains(shape.id)
    }.map { shape in
      var alone = shape
      alone.position = nil
      if let container = shape.container, !tidied.contains(container) {
        alone.container = nil
      }
      return alone
    }
    guard DiagramScene.ShapeFrames.isArrangeable(shapes) else {
      return nil
    }

    return try? Diagram(
      title: diagram.title,
      direction: diagram.direction,
      shapes: shapes,
      connectors: diagram.connectors.filter { connector in
        tidied.contains(connector.from) && tidied.contains(connector.to)
      },
      notes: [],
    )
  }

  /// Where each tidied shape that does not wrap what it holds goes: its frame's origin in the
  /// scene's layout of a diagram of only the tidied shapes, moved with the whole block to where
  /// `TidyPlacement` puts it among what stays. None when nothing is tidied, or
  /// that diagram is not one the layout arranges.
  private static func targets(
    of tidied: Set<ItemIdentifier>,
    finding: Set<ItemIdentifier>,
    in diagram: Diagram,
    on scene: DiagramScene,
    measurer: some TextMeasuring,
  ) -> [ItemIdentifier: Point]? {
    guard let alone = alone(tidied, in: diagram) else {
      return nil
    }

    let shapes = alone.shapes
    let layout = DiagramScene.ShapeFrames(diagram: alone, measurer: measurer)
    let drawn = scene.shapes.filter { shape in
      tidied.contains(shape.id)
    }.map(\.frame)
    guard
      let was = union(of: drawn),
      let laid = union(of: shapes.map(layout.frame(of:)))
    else {
      return nil
    }

    var laidFrames: [ItemIdentifier: Rect] = [:]
    for shape in shapes {
      laidFrames[shape.id] = layout.frame(of: shape)
    }
    let corner = TidyPlacement(
      scene: scene,
      diagram: diagram,
      tidied: tidied,
      finding: finding,
      laidFrames: laidFrames,
    ).origin(of: laid, replacing: was)
    let nesting = ShapeNesting(alone.shapes)
    var targets: [ItemIdentifier: Point] = [:]
    for shape in shapes where !nesting.isWrapping(shape) {
      let frame = layout.frame(of: shape)
      targets[shape.id] = Point(
        x: frame.minX - laid.minX + corner.x,
        y: frame.minY - laid.minY + corner.y,
      )
    }
    return targets
  }

  /// The notes pinned to a tidied shape, or to a connector whose two ends are both tidied.
  private static func notes(
    on tidied: Set<ItemIdentifier>,
    of diagram: Diagram,
  ) -> [ItemIdentifier] {
    var ends: [ItemIdentifier: [ItemIdentifier]] = [:]
    for connector in diagram.connectors {
      ends[connector.id] = [connector.from, connector.to]
    }
    return diagram.notes.filter { note in
      guard let item = note.pinnedTo else {
        return false
      }

      return (ends[item] ?? [item]).allSatisfy(tidied.contains)
    }.map(\.id)
  }

  /// Each finding note's card origin where the scene's room search puts it in the diagram with
  /// the moves applied and those notes given no place; none when the moves do not apply.
  private static func foundCards(
    of finding: Set<ItemIdentifier>,
    in diagram: Diagram,
    after moves: [DiagramEdit],
    measurer: some TextMeasuring,
  ) -> [ItemIdentifier: Point]? {
    let unplaced = finding.map { note in
      DiagramEdit.move(note, to: nil)
    }
    guard let working = try? diagram.applying(moves + unplaced) else {
      return nil
    }

    var cards: [ItemIdentifier: Point] = [:]
    for note in DiagramScene(diagram: working, measurer: measurer).notes
      where finding.contains(note.id)
    {
      cards[note.id] = note.frame.origin
    }
    return cards
  }
}

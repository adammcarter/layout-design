import CoreDiagram
import CoreGeometry

public extension DiagramFragment {
  /// The fragment Copy takes from the selection of the diagram, drawn as the scene: every selected
  /// shape, with every shape a selected frame holds at any depth; every connector both of whose
  /// ends are among those shapes, selected or not; every note pinned to one of those shapes or
  /// connectors, and every selected note, free when its item is not copied; and every selected
  /// figure, whole. A copied shape whose frame is not copied has no container. Each shape, note and
  /// figure is at the place the scene draws it at, keeping whether a person placed it; a frame that
  /// wraps what it holds has no place of its own. None when nothing selected is copied.
  init?(
    copying selection: Set<ItemIdentifier>,
    of diagram: Diagram,
    on scene: DiagramScene,
  ) {
    let nesting = ShapeNesting(diagram.shapes)
    let selectedShapes = selection.intersection(diagram.shapes.map(\.id))
    let shapeIdentifiers = Set(diagram.shapes.map(\.id).filter { identifier in
      !nesting.holders(of: identifier).isDisjoint(with: selectedShapes)
    })
    let connectors = diagram.connectors.filter { connector in
      shapeIdentifiers.contains(connector.from) && shapeIdentifiers.contains(connector.to)
    }
    let copied = shapeIdentifiers.union(connectors.map(\.id))
    let origins = CanvasSession.origins(in: scene)
    let kept = diagram.shapes.filter { shape in
      shapeIdentifiers.contains(shape.id)
    }
    let shapes = kept.map { shape in
      var copy = shape
      copy.container = shape.container.flatMap { container in
        shapeIdentifiers.contains(container) ? container : nil
      }
      copy.position = nesting.isWrapping(shape)
        ? nil
        : Self.place(of: shape.id, saved: shape.position, origins: origins)
      return copy
    }
    let notes = diagram.notes.compactMap { note -> DiagramNote? in
      let isOnCopied = note.pinnedTo.map { item in
        copied.contains(item)
      } ?? false
      guard isOnCopied || selection.contains(note.id) else {
        return nil
      }

      var copy = note
      copy.pinnedTo = isOnCopied ? note.pinnedTo : nil
      copy.position = Self.place(of: note.id, saved: note.position, origins: origins)
      return copy
    }
    let figures = Self.figures(copying: selection, of: diagram, origins: origins)
    guard
      !shapes.isEmpty || !notes.isEmpty || !figures.isEmpty,
      let fragment = try? Diagram(
        title: diagram.title,
        direction: diagram.direction,
        shapes: shapes,
        connectors: connectors,
        notes: notes,
        figures: figures,
      )
    else {
      return nil
    }

    self.init(fragment)
  }

  /// Every selected figure, whole, at the place it is drawn.
  private static func figures(
    copying selection: Set<ItemIdentifier>,
    of diagram: Diagram,
    origins: [ItemIdentifier: Point],
  ) -> [DiagramFigure] {
    diagram.figures.filter { figure in
      selection.contains(figure.id)
    }.map { figure in
      var copy = figure
      copy.position = place(of: figure.id, saved: figure.position, origins: origins)
      return copy
    }
  }

  /// Where the item is drawn, keeping whether a person placed it; its saved place when the
  /// scene does not draw it.
  private static func place(
    of item: ItemIdentifier,
    saved: DiagramPosition?,
    origins: [ItemIdentifier: Point],
  ) -> DiagramPosition? {
    guard let origin = origins[item] else {
      return saved
    }

    return DiagramPosition(point: origin, isPlacedByPerson: saved?.isPlacedByPerson ?? false)
  }
}

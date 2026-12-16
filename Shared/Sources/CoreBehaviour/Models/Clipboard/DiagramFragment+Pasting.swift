import CoreDiagram
import CoreGeometry

public extension DiagramFragment {
  /// The batch that pastes the fragment into the diagram, drawn as the scene: an add for every
  /// shape, frames before what they hold, then every connector, then every note, then every figure,
  /// each with a new readable id free in the diagram and among the others added (a shape's from its
  /// title, a connector's from its new ends, a figure's from its title or else its notation), and
  /// what it points at given the new ids. A figure keeps its title, notation, source and size. Each
  /// shape, note and figure lands at its copied place moved `pasteOffset` across and down for each
  /// step, the first paste of a fragment being step 1, placed by a person. Then, so that nothing
  /// moves by itself, one move for every shape, note and figure of the diagram with no saved place,
  /// where the scene drew it, not placed by a person. Empty when the fragment holds nothing, or its
  /// adds would not apply.
  func pasting(
    into diagram: Diagram,
    on scene: DiagramScene,
    step: Int,
  ) -> [DiagramEdit] {
    let offset = Self.pasteOffset * Double(step)
    var working = diagram
    var renamed: [ItemIdentifier: ItemIdentifier] = [:]
    var adds: [DiagramEdit] = []
    for shape in Self.framesFirst(self.diagram.shapes) {
      var copy = shape
      copy.id = working.newShapeIdentifier(titled: shape.title)
      copy.container = shape.container.flatMap { renamed[$0] }
      copy.position = Self.moved(shape.position, by: offset)
      guard Self.add(.addShape(copy), to: &working, in: &adds) else {
        return []
      }

      renamed[shape.id] = copy.id
    }
    for connector in self.diagram.connectors {
      guard let from = renamed[connector.from], let to = renamed[connector.to] else {
        return []
      }

      var copy = connector
      copy.id = working.newConnectorIdentifier(from: from, to: to)
      copy.from = from
      copy.to = to
      guard Self.add(.addConnector(copy), to: &working, in: &adds) else {
        return []
      }

      renamed[connector.id] = copy.id
    }
    for note in self.diagram.notes {
      var copy = note
      copy.id = working.newNoteIdentifier()
      copy.pinnedTo = note.pinnedTo.flatMap { renamed[$0] }
      copy.position = Self.moved(note.position, by: offset)
      guard Self.add(.addNote(copy), to: &working, in: &adds) else {
        return []
      }
    }
    for figure in self.diagram.figures {
      guard Self.add(
        .addFigure(Self.copy(of: figure, into: working, by: offset)),
        to: &working,
        in: &adds,
      ) else {
        return []
      }
    }
    guard !adds.isEmpty else {
      return []
    }

    return adds + UnplacedPins.edits(on: working, origins: CanvasSession.origins(in: scene))
  }

  /// The figure with a new readable id free in the diagram, from its title or else its notation, at
  /// its copied place moved by the offset, placed by a person.
  private static func copy(
    of figure: DiagramFigure,
    into diagram: Diagram,
    by offset: Double,
  ) -> DiagramFigure {
    var copy = figure
    copy.id = diagram.newFigureIdentifier(titled: figure.title, fallback: figure.notation.rawValue)
    copy.position = moved(figure.position, by: offset)
    return copy
  }

  /// Applies the add to the diagram so far and keeps it, and says whether it applied.
  private static func add(
    _ edit: DiagramEdit,
    to working: inout Diagram,
    in adds: inout [DiagramEdit],
  ) -> Bool {
    guard let next = try? working.applying([edit]) else {
      return false
    }

    working = next
    adds.append(edit)
    return true
  }

  /// The shapes in their order, except that a frame not yet added comes just before the first
  /// shape it holds.
  private static func framesFirst(_ shapes: [DiagramShape]) -> [DiagramShape] {
    let byIdentifier = Dictionary(
      shapes.map { shape in
        (shape.id, shape)
      },
      uniquingKeysWith: { first, _ in first },
    )
    var ordered: [DiagramShape] = []
    var added: Set<ItemIdentifier> = []
    for shape in shapes {
      var chain: [DiagramShape] = []
      var next: DiagramShape? = shape
      while let current = next, !added.contains(current.id) {
        chain.append(current)
        added.insert(current.id)
        next = current.container.flatMap { byIdentifier[$0] }
      }
      ordered += chain.reversed()
    }
    return ordered
  }

  /// The place moved across and down by the offset, placed by a person; none stays none.
  private static func moved(
    _ position: DiagramPosition?,
    by offset: Double,
  ) -> DiagramPosition? {
    position.map { position in
      DiagramPosition(
        point: Point(x: position.point.x + offset, y: position.point.y + offset),
        isPlacedByPerson: true,
      )
    }
  }
}

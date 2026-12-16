extension DiagramDraft {
  /// The edits that put back what a removal took, made on the draft as it was before the
  /// removal, given the draft after it: every shape it took, at its place among the shapes,
  /// first to last; every shape it moved up to another container, given its own back; then
  /// every connector, every note and every figure it took, each at its place in its list,
  /// first to last.
  /// Put back in that order, each item finds what it points at, and each lands where it was.
  func restoring(removedIn after: DiagramDraft) -> [DiagramEdit] {
    let kept = Dictionary(
      after.shapes.map { shape in
        (shape.id, shape)
      },
      uniquingKeysWith: { first, _ in first },
    )
    var shapesBack: [DiagramEdit] = []
    var containersBack: [DiagramEdit] = []
    for (place, shape) in shapes.enumerated() {
      if let stayed = kept[shape.id] {
        if stayed != shape {
          containersBack.append(.changeShape(shape))
        }
      } else {
        shapesBack.append(.insertShape(shape, place: place))
      }
    }

    let keptConnectors = Set(after.connectors.map(\.id))
    let connectorsBack = connectors.enumerated().compactMap { place, connector -> DiagramEdit? in
      keptConnectors.contains(connector.id) ? nil : .insertConnector(connector, place: place)
    }
    let keptNotes = Set(after.notes.map(\.id))
    let notesBack = notes.enumerated().compactMap { place, note -> DiagramEdit? in
      keptNotes.contains(note.id) ? nil : .insertNote(note, place: place)
    }
    let keptFigures = Set(after.figures.map(\.id))
    let figuresBack = figures.enumerated().compactMap { place, figure -> DiagramEdit? in
      keptFigures.contains(figure.id) ? nil : .insertFigure(figure, place: place)
    }
    return shapesBack + containersBack + connectorsBack + notesBack + figuresBack
  }
}

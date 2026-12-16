/// Checks a diagram's items against every rule, in a fixed order, and throws the first
/// broken rule it finds.
struct DiagramValidator {
  let shapes: [DiagramShape]
  let connectors: [DiagramConnector]
  let notes: [DiagramNote]
  let figures: [DiagramFigure]

  private let shapesByIdentifier: [ItemIdentifier: DiagramShape]
  private let connectorIdentifiers: Set<ItemIdentifier>
  private let noteIdentifiers: Set<ItemIdentifier>
  private let figureIdentifiers: Set<ItemIdentifier>

  init(
    shapes: [DiagramShape],
    connectors: [DiagramConnector],
    notes: [DiagramNote],
    figures: [DiagramFigure],
  ) {
    self.shapes = shapes
    self.connectors = connectors
    self.notes = notes
    self.figures = figures

    shapesByIdentifier = Dictionary(
      zip(shapes.map(\.id), shapes),
      uniquingKeysWith: { first, _ in first },
    )
    connectorIdentifiers = Set(connectors.map(\.id))
    noteIdentifiers = Set(notes.map(\.id))
    figureIdentifiers = Set(figures.map(\.id))
  }

  func validate() throws(DiagramError) {
    try checkFigureCount()
    try checkIdentifiersAreUnique()
    try checkConnectorEnds()
    try checkContainers()
    try checkNoteTargets()
    try checkTextOnlyShapesHaveTitles()
    try checkFigureTexts()
    try checkNumbers()
  }

  private func checkFigureCount() throws(DiagramError) {
    if figures.count > Diagram.maximumFigureCount {
      throw .tooManyFigures(count: figures.count)
    }
  }

  private func checkIdentifiersAreUnique() throws(DiagramError) {
    var seen = Set<ItemIdentifier>()
    let identifiers = shapes.map(\.id) + connectors.map(\.id) + notes.map(\.id)
      + figures.map(\.id)

    for identifier in identifiers where !seen.insert(identifier).inserted {
      throw .duplicateIdentifier(identifier)
    }
  }

  private func checkConnectorEnds() throws(DiagramError) {
    for connector in connectors {
      for end in [connector.from, connector.to] where shapesByIdentifier[end] == nil {
        if connectorIdentifiers.contains(end)
          || noteIdentifiers.contains(end)
          || figureIdentifiers.contains(end)
        {
          throw .connectorEndNotAShape(
            connector: connector.id,
            end: end,
          )
        }

        throw .connectorEndNotFound(
          connector: connector.id,
          end: end,
        )
      }
    }
  }

  private func checkContainers() throws(DiagramError) {
    for shape in shapes {
      guard let container = shape.container else {
        continue
      }

      guard let containingShape = shapesByIdentifier[container] else {
        throw .containerNotFound(
          shape: shape.id,
          container: container,
        )
      }

      guard containingShape.form == .frame else {
        throw .containerNotAFrame(
          shape: shape.id,
          container: container,
        )
      }
    }

    if let looping = shapes.first(where: isInContainerLoop) {
      throw .containerLoop(shape: looping.id)
    }
  }

  /// Whether following containers upward from the shape comes back to it. A loop holds at
  /// most every shape, so the walk stops after that many steps.
  private func isInContainerLoop(_ shape: DiagramShape) -> Bool {
    var current = shape.container
    var steps = 0

    while let identifier = current, steps < shapes.count {
      if identifier == shape.id {
        return true
      }

      current = shapesByIdentifier[identifier]?.container
      steps += 1
    }

    return false
  }

  private func checkNoteTargets() throws(DiagramError) {
    for note in notes {
      guard let target = note.pinnedTo else {
        continue
      }

      if shapesByIdentifier[target] != nil || connectorIdentifiers.contains(target) {
        continue
      }

      if noteIdentifiers.contains(target) {
        throw .noteTargetIsANote(
          note: note.id,
          target: target,
        )
      }

      if figureIdentifiers.contains(target) {
        throw .noteTargetIsAFigure(
          note: note.id,
          target: target,
        )
      }

      throw .noteTargetNotFound(
        note: note.id,
        target: target,
      )
    }
  }

  private func checkTextOnlyShapesHaveTitles() throws(DiagramError) {
    if let untitled = shapes.first(where: isTextWithNothingToShow) {
      throw .textOnlyShapeWithoutTitle(untitled.id)
    }
  }

  /// A text-only shape draws nothing but its title, so a title of only white space
  /// leaves it invisible.
  private func isTextWithNothingToShow(_ shape: DiagramShape) -> Bool {
    shape.form == .textOnly && shape.title.allSatisfy(\.isWhitespace)
  }

  /// A figure's source must draw something and both its texts must fit their limits,
  /// counted in UTF-16 units, as Mermaid counts them, so one character carrying thousands of
  /// combining marks is as long as its marks.
  private func checkFigureTexts() throws(DiagramError) {
    for figure in figures {
      if figure.source.allSatisfy(\.isWhitespace) {
        throw .figureSourceBlank(figure.id)
      }

      if figure.source.utf16.count > Diagram.maximumFigureSourceLength {
        throw .figureSourceTooLong(figure.id)
      }

      if figure.title.utf16.count > Diagram.maximumFigureTitleLength {
        throw .figureTitleTooLong(figure.id)
      }
    }
  }
}

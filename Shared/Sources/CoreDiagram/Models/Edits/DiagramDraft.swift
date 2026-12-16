import CoreGeometry

/// A working copy of a diagram's parts that edits are made on, one at a time.
///
/// It checks only what each edit needs when its turn comes: that an added id is free, that
/// a changed, moved, resized or removed item exists and is of the right sort, and that what
/// an added or changed item points at exists. The diagram's own rules are checked once, on
/// the finished result.
struct DiagramDraft {
  var title: String
  var direction: FlowDirection
  var shapes: [DiagramShape]
  var connectors: [DiagramConnector]
  var notes: [DiagramNote]
  var figures: [DiagramFigure]
  var sorts: [ItemIdentifier: ItemSort]

  init(_ diagram: Diagram) {
    title = diagram.title
    direction = diagram.direction
    shapes = diagram.shapes
    connectors = diagram.connectors
    notes = diagram.notes
    figures = diagram.figures

    sorts = [:]
    sorts.reserveCapacity(shapes.count + connectors.count + notes.count + figures.count)
    for shape in shapes {
      sorts[shape.id] = .shape
    }
    for connector in connectors {
      sorts[connector.id] = .connector
    }
    for note in notes {
      sorts[note.id] = .note
    }
    for figure in figures {
      sorts[figure.id] = .figure
    }
  }

  mutating func apply(_ edit: DiagramEdit) throws(DiagramError) {
    switch edit {
    case let .setTitle(title):
      self.title = title
    case let .setDirection(direction):
      self.direction = direction
    case let .addShape(shape):
      try add(shape, at: nil)
    case let .addConnector(connector):
      try add(connector, at: nil)
    case let .addNote(note):
      try add(note, at: nil)
    case .move, .resize, .reorder:
      try applyPlacement(edit)
    case let .remove(identifier):
      try remove(identifier)
    case .changeShape, .changeConnector, .changeNote, .changeFigure:
      try applyChange(edit)
    case .insertShape, .insertConnector, .insertNote, .addFigure, .insertFigure:
      try applyInsert(edit)
    }
  }

  private mutating func applyPlacement(_ edit: DiagramEdit) throws(DiagramError) {
    switch edit {
    case let .move(identifier, position):
      try move(identifier, to: position)
    case let .resize(identifier, size):
      try resize(identifier, to: size)
    case let .reorder(identifier, place):
      try reorder(identifier, to: place)
    default:
      return
    }
  }

  private mutating func applyInsert(_ edit: DiagramEdit) throws(DiagramError) {
    switch edit {
    case let .insertShape(shape, place):
      try add(shape, at: place)
    case let .insertConnector(connector, place):
      try add(connector, at: place)
    case let .insertNote(note, place):
      try add(note, at: place)
    case let .addFigure(figure):
      try add(figure, at: nil)
    case let .insertFigure(figure, place):
      try add(figure, at: place)
    default:
      return
    }
  }

  private mutating func applyChange(_ edit: DiagramEdit) throws(DiagramError) {
    switch edit {
    case let .changeShape(shape):
      try change(shape)
    case let .changeConnector(connector):
      try change(connector)
    case let .changeNote(note):
      try change(note)
    case let .changeFigure(figure):
      try figures[figureIndex(figure.id)] = figure
    default:
      return
    }
  }

  /// Adds the shape at the place among the shapes, or after every other with none.
  private mutating func add(
    _ shape: DiagramShape,
    at place: Int?,
  ) throws(DiagramError) {
    try claim(shape.id, as: .shape)
    try shapes.insert(shape, at: Self.index(for: place, of: shape.id, count: shapes.count))
    try checkReferences(of: shape)
  }

  /// Adds the connector at the place among the connectors, or after every other with none.
  private mutating func add(
    _ connector: DiagramConnector,
    at place: Int?,
  ) throws(DiagramError) {
    try claim(connector.id, as: .connector)
    try connectors.insert(
      connector,
      at: Self.index(for: place, of: connector.id, count: connectors.count),
    )
    try checkReferences(of: connector)
  }

  /// Adds the note at the place among the notes, or after every other with none.
  private mutating func add(
    _ note: DiagramNote,
    at place: Int?,
  ) throws(DiagramError) {
    try claim(note.id, as: .note)
    try notes.insert(note, at: Self.index(for: place, of: note.id, count: notes.count))
    try checkReferences(of: note)
  }

  /// Adds the figure at the place among the figures, or after every other with none. A figure
  /// points at nothing, so there is nothing more to check.
  private mutating func add(
    _ figure: DiagramFigure,
    at place: Int?,
  ) throws(DiagramError) {
    try claim(figure.id, as: .figure)
    try figures.insert(figure, at: Self.index(for: place, of: figure.id, count: figures.count))
  }

  /// Where an added item goes in a list of the count: at the place, from 0 to the count, or
  /// last with none.
  private static func index(
    for place: Int?,
    of identifier: ItemIdentifier,
    count: Int,
  ) throws(DiagramError) -> Int {
    guard let place else {
      return count
    }
    guard (0 ... count).contains(place) else {
      throw .placeOutOfRange(item: identifier, place: place)
    }

    return place
  }

  private mutating func change(_ shape: DiagramShape) throws(DiagramError) {
    try shapes[shapeIndex(shape.id)] = shape
    try checkReferences(of: shape)
  }

  private mutating func change(_ connector: DiagramConnector) throws(DiagramError) {
    try connectors[connectorIndex(connector.id)] = connector
    try checkReferences(of: connector)
  }

  private mutating func change(_ note: DiagramNote) throws(DiagramError) {
    try notes[noteIndex(note.id)] = note
    try checkReferences(of: note)
  }

  private mutating func move(
    _ identifier: ItemIdentifier,
    to position: DiagramPosition?,
  ) throws(DiagramError) {
    switch try sort(of: identifier) {
    case .note:
      try notes[noteIndex(identifier)].position = position
    case .figure:
      try figures[figureIndex(identifier)].position = position
    case .shape, .connector:
      try shapes[shapeIndex(identifier)].position = position
    }
  }

  private mutating func resize(
    _ identifier: ItemIdentifier,
    to size: Size?,
  ) throws(DiagramError) {
    try shapes[shapeIndex(identifier)].size = size
  }

  private mutating func claim(
    _ identifier: ItemIdentifier,
    as sort: ItemSort,
  ) throws(DiagramError) {
    guard sorts[identifier] == nil else {
      throw .duplicateIdentifier(identifier)
    }

    sorts[identifier] = sort
  }
}

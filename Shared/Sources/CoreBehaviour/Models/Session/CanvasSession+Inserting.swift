import CoreDiagram
import CoreGeometry
import CoreLayout

public extension CanvasSession {
  /// The batch that inserts a shape made from the template around the point, over the stored
  /// diagram drawn as the scene: one add of the template with a readable new id from its title,
  /// at the size the scene gives it, placed by a person with its middle at the point when it
  /// covers nothing there and keeps `Arrangement.boxGap` from everything, else at the spot
  /// `RoomSearch` finds nearest it (`DiagramScene.insertionOrigin(for:around:of:)`); then, so
  /// that nothing moves by itself, one move for every shape and note with no saved place, where
  /// the scene drew it, not placed by a person. None whenever the session is not at rest, or
  /// the add would not apply.
  func insertion(
    of shape: DiagramShape,
    around centre: Point,
    on scene: DiagramScene,
    of diagram: Diagram,
    measurer: some TextMeasuring,
  ) -> Insertion? {
    guard isAtRest else {
      return nil
    }

    var added = shape
    added.id = diagram.newShapeIdentifier(titled: shape.title)
    added.position = nil
    let pins = UnplacedPins.edits(on: diagram, origins: Self.origins(in: scene))
    guard
      let working = try? diagram.applying([.addShape(added)]),
      let frame = DiagramScene(diagram: working, measurer: measurer).shapes.first(where: {
        $0.id == added.id
      })?.frame
    else {
      return nil
    }

    added.position = DiagramPosition(
      point: scene.insertionOrigin(for: frame.size, around: centre, of: diagram),
      isPlacedByPerson: true,
    )
    return Self.insertion(adding: .addShape(added), item: added.id, and: pins, to: diagram)
  }

  /// The batch that inserts a note made from the template, with a readable new id. With exactly
  /// one item selected that is a shape or a connector, the note is pinned to it at the place
  /// the scene's own room search gives it as the last note of the stored diagram, not placed by
  /// a person; otherwise it
  /// is free, placed by a person around the point as `insertion(of:around:on:of:measurer:)`
  /// places a shape. Then the same moves for every shape and note with no saved place. None
  /// whenever the session is not at rest, or the add would not apply.
  func noteInsertion(
    of note: DiagramNote,
    around centre: Point,
    on scene: DiagramScene,
    of diagram: Diagram,
    measurer: some TextMeasuring,
  ) -> Insertion? {
    guard isAtRest else {
      return nil
    }

    var added = note
    added.id = diagram.newNoteIdentifier()
    added.position = nil
    added.pinnedTo = pinTarget(in: diagram)
    let pins = UnplacedPins.edits(on: diagram, origins: Self.origins(in: scene))
    guard
      let working = try? diagram.applying([.addNote(added)]),
      let card = DiagramScene(diagram: working, measurer: measurer).notes.first(where: {
        $0.id == added.id
      })?.frame
    else {
      return nil
    }

    added.position = added.pinnedTo == nil
      ? DiagramPosition(
        point: scene.insertionOrigin(for: card.size, around: centre, of: diagram),
        isPlacedByPerson: true,
      )
      : DiagramPosition(point: card.origin, isPlacedByPerson: false)
    return Self.insertion(adding: .addNote(added), item: added.id, and: pins, to: diagram)
  }
}

extension CanvasSession {
  /// The add followed by the pins, when they apply to the diagram.
  static func insertion(
    adding add: DiagramEdit,
    item: ItemIdentifier,
    and pins: [DiagramEdit],
    to diagram: Diagram,
  ) -> Insertion? {
    let edits = [add] + pins
    guard (try? diagram.applying(edits)) != nil else {
      return nil
    }

    return Insertion(edits: edits, item: item)
  }

  /// The one selected item a new note is pinned to: a shape or a connector of the diagram;
  /// none when the selection is anything else.
  private func pinTarget(in diagram: Diagram) -> ItemIdentifier? {
    guard selection.count == 1, let item = selection.first else {
      return nil
    }

    let targets = diagram.shapes.map(\.id) + diagram.connectors.map(\.id)
    return targets.contains(item) ? item : nil
  }
}

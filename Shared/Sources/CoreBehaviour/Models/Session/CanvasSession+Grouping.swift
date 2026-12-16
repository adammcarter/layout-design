import CoreDiagram

public extension CanvasSession {
  /// The batch that puts the selected shapes of the stored diagram, drawn as the scene, in a new
  /// group made from the template. The shapes grouped are the selected ones that no other
  /// selected shape holds; notes and connectors are left out. They must all sit in one
  /// container, or all at the top, and be more than one group alone. The batch inserts the
  /// template, with a readable new id from its title, no place and no size, so it wraps what it
  /// holds, into that container, just before the first of them in the diagram's order; then
  /// changes each of them to sit in it; then, so that nothing moves by itself, one move for
  /// every shape and note with no saved place, where the scene drew it, not placed by a person.
  /// None when nothing can be grouped, the batch would not apply, or the session is not at rest.
  func grouping(
    with template: DiagramShape,
    on scene: DiagramScene,
    of diagram: Diagram,
  ) -> Insertion? {
    let nesting = ShapeNesting(diagram.shapes)
    let grouped = diagram.shapes.enumerated().filter { _, shape in
      selection.contains(shape.id)
        && nesting.holders(of: shape.id).subtracting([shape.id]).isDisjoint(with: selection)
    }
    guard
      isAtRest,
      let place = grouped.first?.offset,
      let first = grouped.first?.element,
      grouped.allSatisfy({ $0.element.container == first.container }),
      grouped.count > 1 || !Self.isGroup(first, in: diagram)
    else {
      return nil
    }

    var group = template
    group.id = diagram.newShapeIdentifier(titled: template.title)
    group.container = first.container
    group.position = nil
    group.size = nil
    let moves = grouped.map { _, shape in
      var held = shape
      held.container = group.id
      return DiagramEdit.changeShape(held)
    }
    let edits = [.insertShape(group, place: place)] + moves
      + UnplacedPins.edits(on: diagram, origins: Self.origins(in: scene))
    guard (try? diagram.applying(edits)) != nil else {
      return nil
    }

    return Insertion(edits: edits, item: group.id)
  }

  /// The batch that takes the selected groups of the stored diagram, drawn as the scene, away:
  /// one removal for each selected frame that holds a shape, in the diagram's order, each of the
  /// diagram as the removals before it left it, so what each held moves up to its own container
  /// (`DiagramEdit.remove`, which also takes the connectors joined to the group and the notes
  /// pinned to it or to them); then, so that nothing moves by itself, one move for every shape
  /// and note left with no saved place, where the scene drew it, not placed by a person, so what
  /// the groups held stays where it was drawn. Its selection is every shape the groups held that
  /// is still there. None when no group is selected, the batch would not apply, or the session
  /// is not at rest.
  func ungrouping(
    on scene: DiagramScene,
    of diagram: Diagram,
  ) -> Ungrouping? {
    let groups = diagram.shapes.filter { shape in
      selection.contains(shape.id) && Self.isGroup(shape, in: diagram)
    }
    guard isAtRest, !groups.isEmpty else {
      return nil
    }

    let removed = Set(groups.map(\.id))
    var remaining = diagram
    var removals: [DiagramEdit] = []
    for group in groups {
      let removal = DiagramEdit.remove(group.id)
      guard let next = try? remaining.applying([removal]) else {
        return nil
      }

      remaining = next
      removals.append(removal)
    }

    let held = diagram.shapes.filter { shape in
      shape.container.map(removed.contains) == true && !removed.contains(shape.id)
    }
    return Ungrouping(
      edits: removals + UnplacedPins.edits(on: remaining, origins: Self.origins(in: scene)),
      selection: Set(held.map(\.id)),
    )
  }

  /// Selects exactly the items, and nothing else.
  mutating func select(_ items: Set<ItemIdentifier>) {
    selection = items
  }
}

extension CanvasSession {
  /// Whether the shape is a group: a frame that holds some shape.
  static func isGroup(
    _ shape: DiagramShape,
    in diagram: Diagram,
  ) -> Bool {
    shape.form == .frame && diagram.shapes.contains { $0.container == shape.id }
  }
}

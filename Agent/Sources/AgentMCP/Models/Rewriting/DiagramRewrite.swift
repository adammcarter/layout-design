import CoreDiagram

/// A whole diagram set_diagram was asked for, in the agent's words, and the one batch of edits
/// that turns a diagram into it. Ids left out are made within the call alone, so a box sent
/// again under its name meets its own id in the file and keeps its saved place and size.
struct DiagramRewrite {
  let title: String
  let direction: FlowDirection
  let nodes: [NodeRequest]
  let edges: [EdgeRequest]
  let notes: [NoteRequest]

  init(_ arguments: ToolArguments) throws(AgentToolError) {
    title = arguments.string("title") ?? ""
    direction = arguments.string("direction") == "right" ? .right : .down

    var nodes: [NodeRequest] = []
    var edges: [EdgeRequest] = []
    var notes: [NoteRequest] = []
    do throws(NodeRefusal) {
      for fields in arguments.objects("nodes") {
        try nodes.append(NodeRequest(fields))
      }
    } catch {
      throw .nodeRefused(error)
    }
    do throws(EdgeRefusal) {
      for fields in arguments.objects("edges") {
        try edges.append(EdgeRequest(fields))
      }
    } catch {
      throw .edgeRefused(error)
    }
    do throws(ItemRefusal) {
      for fields in arguments.objects("notes") {
        try notes.append(NoteRequest(fields))
      }
    } catch {
      throw .itemRefused(error)
    }

    self.nodes = nodes
    self.edges = edges
    self.notes = notes
  }

  /// The edits that turn the diagram into the target, the one asked for: every old note and
  /// arrow and every box not asked for removed, every figure kept; new boxes added outside any
  /// group, then every box set to
  /// what was asked, inside its group, in the call's order; then the arrows and notes added. A
  /// box already there keeps its saved place and size, and a note already there with the same
  /// id, words and pin keeps its place.
  func edits(
    replacing diagram: Diagram,
    with target: Diagram,
  ) -> [DiagramEdit] {
    var existing: [ItemIdentifier: DiagramShape] = [:]
    for shape in diagram.shapes {
      existing[shape.id] = shape
    }
    let wanted = Set(target.shapes.map(\.id))
    let unwanted = diagram.shapes.map(\.id).filter { identifier in
      !wanted.contains(identifier)
    }

    var edits: [DiagramEdit] = [.setTitle(title), .setDirection(direction)]
    edits += (diagram.notes.map(\.id) + diagram.connectors.map(\.id) + unwanted)
      .map(DiagramEdit.remove)

    for shape in target.shapes where existing[shape.id] == nil {
      edits.append(.addShape(Self.outsideAnyGroup(shape)))
    }
    for (place, shape) in target.shapes.enumerated() {
      var final = shape
      final.position = existing[shape.id]?.position
      final.size = existing[shape.id]?.size
      edits.append(.changeShape(final))
      edits.append(.reorder(shape.id, place: place))
    }

    edits += target.connectors.map(DiagramEdit.addConnector)
    edits += target.notes.map { note in
      var final = note
      if let old = diagram.notes.first(where: { $0.id == note.id }),
         old.text == note.text, old.pinnedTo == note.pinnedTo
      {
        final.position = old.position
      }
      return .addNote(final)
    }
    return edits
  }

  /// The diagram asked for, built from the call alone, so its ids are made there and every
  /// reference is checked there: a parent may be any group in the call, an arrow's ends and a
  /// note's pin must be in it. Shapes go in outside any group first, then into their groups,
  /// so a group may come after what it holds.
  func target() throws(DiagramError) -> Diagram {
    var built = Diagram(title: title, direction: direction)
    var shapes: [DiagramShape] = []
    for node in nodes {
      let shape = try node.makeShape(id: node.identifier(in: built))
      built = try built.applying([.addShape(Self.outsideAnyGroup(shape))])
      shapes.append(shape)
    }
    built = try built.applying(shapes.map(DiagramEdit.changeShape))

    for edge in edges {
      let connector = try edge.makeConnector(id: edge.identifier(in: built))
      built = try built.applying([.addConnector(connector)])
    }
    for request in notes {
      let note = try request.makeNote(id: built.newNoteIdentifier())
      built = try built.applying([.addNote(note)])
    }
    return built
  }

  private static func outsideAnyGroup(_ shape: DiagramShape) -> DiagramShape {
    var free = shape
    free.container = nil
    return free
  }
}

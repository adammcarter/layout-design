import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// Group puts the selected shapes that share a container in a new wrapping group, just behind
/// the backmost of them; Ungroup takes the selected groups away and keeps what they held where
/// it was drawn.
struct CanvasSessionGroupingTests {
  /// The group template AppUI hands in: a frame titled Group with a stand-in id.
  static func template() throws -> DiagramShape {
    try Sample.shape("template", form: .frame, title: "Group")
  }

  /// The grouping of the named items, and the diagram once it is saved.
  static func group(
    selecting names: [String],
    in diagram: Diagram,
  ) throws -> (grouping: Insertion?, after: Diagram) {
    let grouping = try ArrangeSample.session(selecting: names).grouping(
      with: template(),
      on: DragSample.scene(of: diagram),
      of: diagram,
    )
    return try (grouping, grouping.map { made in
      try diagram.applying(made.edits)
    } ?? diagram)
  }

  /// The ungrouping of the named items, and the diagram once it is saved.
  static func ungroup(
    selecting names: [String],
    in diagram: Diagram,
  ) throws -> (ungrouping: Ungrouping?, after: Diagram) {
    let ungrouping = try ArrangeSample.session(selecting: names).ungrouping(
      on: DragSample.scene(of: diagram),
      of: diagram,
    )
    return try (ungrouping, ungrouping.map { made in
      try diagram.applying(made.edits)
    } ?? diagram)
  }

  /// The named shape of the diagram.
  static func shape(
    _ name: String,
    in diagram: Diagram,
  ) throws -> DiagramShape {
    try #require(diagram.shapes.first { $0.id.rawValue == name })
  }

  @Test
  func `the new group holds exactly the selected shapes, behind the backmost, titled Group`(
  ) throws {
    let diagram = try DragSample.placed()
    let before = ArrangeSample.places(in: diagram)

    let (grouping, after) = try Self.group(selecting: ["c", "b"], in: diagram)

    let made = try #require(grouping)
    #expect(made.item.rawValue == "group")
    #expect(after.shapes.map(\.id.rawValue) == ["a", "group", "b", "c"])
    let group = try Self.shape("group", in: after)
    var expected = try Self.template()
    expected.id = made.item
    #expect(group == expected)
    #expect(group.container == nil)
    #expect(group.size == nil)
    #expect(after.shapes.filter { $0.container == made.item }.map(\.id.rawValue) == ["b", "c"])
    let places = ArrangeSample.places(in: after)
    for (name, place) in before {
      #expect(places[name] == place, "\(name)")
    }
    let frame = try #require(places["group"])
    for name in ["b", "c"] {
      let inside = try #require(places[name])
      #expect(frame.union(inside) == frame, "\(name)")
    }
  }

  @Test
  func `a second group gets the next readable id, and notes and arrows are left out`() throws {
    let diagram = try ArrangeSample.boxes()
    let (first, grouped) = try Self.group(selecting: ["p", "note-2", "p--q"], in: diagram)
    try #require(first?.item.rawValue == "group")

    let (second, after) = try Self.group(selecting: ["q", "r"], in: grouped)

    #expect(second?.item.rawValue == "group-2")
    #expect(try Self.shape("p", in: grouped).container?.rawValue == "group")
    #expect(grouped.notes.map(\.id) == diagram.notes.map(\.id))
    #expect(grouped.notes.map(\.pinnedTo) == diagram.notes.map(\.pinnedTo))
    #expect(grouped.connectors == diagram.connectors)
    #expect(after.shapes.filter { $0.container == second?.item }.map(\.id.rawValue) == ["q", "r"])
  }

  @Test
  func `grouping boxes inside a group puts the new group inside that group`() throws {
    let diagram = try DragSample.nested()
    let before = ArrangeSample.places(in: diagram)

    let (grouping, after) = try Self.group(selecting: ["y", "inner"], in: diagram)

    let made = try #require(grouping)
    let group = try Self.shape(made.item.rawValue, in: after)
    #expect(group.container?.rawValue == "outer")
    #expect(after.shapes.map(\.id.rawValue) == [
      "outer",
      "group",
      "inner",
      "x",
      "y",
      "holder",
      "z",
      "w",
    ])
    #expect(try Self.shape("inner", in: after).container == made.item)
    #expect(try Self.shape("y", in: after).container == made.item)
    let places = ArrangeSample.places(in: after)
    for name in ["x", "y", "inner", "holder", "z", "w"] {
      #expect(places[name] == before[name], "\(name)")
    }
    let outer = try #require(places["outer"])
    let wasOuter = try #require(before["outer"])
    #expect(outer != wasOuter)
    #expect(outer.union(wasOuter) == outer)
  }

  @Test
  func `a shape held by another selected shape goes in with its holder, not by itself`() throws {
    let diagram = try DragSample.nested()

    let (grouping, after) = try Self.group(selecting: ["inner", "x", "y"], in: diagram)

    let made = try #require(grouping)
    #expect(try Self.shape("inner", in: after).container == made.item)
    #expect(try Self.shape("y", in: after).container == made.item)
    #expect(try Self.shape("x", in: after).container?.rawValue == "inner")
  }

  @Test(arguments: [["x", "y"], ["z", "w"], ["holder"], ["inner", "x"], ["note-3"], ["a--b"], []])
  func `shapes in different containers, or nothing groupable, give no group`(
    selected: [String],
  ) throws {
    let diagram = try selected.contains("note-3") || selected.contains("a--b")
      ? DragSample.noted()
      : DragSample.nested()

    let (grouping, _) = try Self.group(selecting: selected, in: diagram)

    #expect(grouping == nil)
  }

  @Test
  func `on a diagram never dragged grouping moves nothing and pins everything else`() throws {
    let diagram = try DragSample.arranged()
    let before = ArrangeSample.places(in: diagram)

    let (grouping, after) = try Self.group(selecting: ["c", "e"], in: diagram)

    try #require(grouping != nil)
    let places = ArrangeSample.places(in: after)
    for (name, place) in before where !["outer", "inner"].contains(name) {
      #expect(places[name] == place, "\(name)")
    }
  }

  @Test
  func `ungrouping a sized group keeps what it held where it was, and selects it`() throws {
    let diagram = try DragSample.nested()
    let before = ArrangeSample.places(in: diagram)

    let (ungrouping, after) = try Self.ungroup(selecting: ["holder"], in: diagram)

    let made = try #require(ungrouping)
    #expect(!after.shapes.contains { $0.id.rawValue == "holder" })
    #expect(try Self.shape("z", in: after).container == nil)
    let held = try Sample.identifier("z")
    #expect(made.selection == [held])
    #expect(ArrangeSample.places(in: after)["z"] == before["z"])
  }

  @Test(
    arguments: [
      (["inner"], ["x"]),
      (["inner", "holder"], ["x", "z"]),
      (["outer", "inner"], ["x", "y"]),
      (["outer"], ["inner", "y"]),
      (["inner", "w", "x--w"], ["x"]),
    ],
  )
  func `ungrouping moves what the groups held up to their containers, where it was drawn`(
    selected: [String],
    children: [String],
  ) throws {
    let diagram = try DragSample.nested()
    let before = ArrangeSample.places(in: diagram)

    let (ungrouping, after) = try Self.ungroup(selecting: selected, in: diagram)

    let made = try #require(ungrouping)
    #expect(Set(made.selection.map(\.rawValue)) == Set(children))
    let places = ArrangeSample.places(in: after)
    for name in ["x", "y", "z", "w"] {
      #expect(places[name] == before[name], "\(name)")
    }
    for name in selected where ["outer", "inner", "holder"].contains(name) {
      #expect(!after.shapes.contains { $0.id.rawValue == name }, "\(name)")
    }
    let removed = Set(selected)
    for shape in diagram.shapes where !removed.contains(shape.id.rawValue) {
      var container = shape.container
      while let held = container, removed.contains(held.rawValue) {
        container = try Self.shape(held.rawValue, in: diagram).container
      }
      #expect(try Self.shape(shape.id.rawValue, in: after).container == container)
    }
  }

  @Test(arguments: [["inner"], ["outer"], ["outer", "inner"]])
  func `on a diagram never dragged, ungrouping moves nothing and pins everything else`(
    selected: [String],
  ) throws {
    let diagram = try DragSample.arranged()
    let before = ArrangeSample.places(in: diagram)

    let (ungrouping, after) = try Self.ungroup(selecting: selected, in: diagram)

    try #require(ungrouping != nil)
    let places = ArrangeSample.places(in: after)
    for (name, place) in before where !["outer", "inner"].contains(name) {
      #expect(places[name] == place, "\(name)")
    }
  }

  @Test
  func `a note on an ungrouped group goes with it, as removing the group takes it`() throws {
    let diagram = try DragSample.nested().applying([
      .addNote(Sample.note("note-1", pinnedTo: "holder")),
      .addConnector(Sample.connector("w--holder", from: "w", to: "holder")),
    ])

    let (_, after) = try Self.ungroup(selecting: ["holder"], in: diagram)

    #expect(after.notes.isEmpty)
    #expect(!after.connectors.contains { $0.id.rawValue == "w--holder" })
  }

  @Test(arguments: [["w"], ["x--w"], [], ["x", "y"]])
  func `with no group selected there is nothing to ungroup`(selected: [String]) throws {
    let (ungrouping, _) = try Self.ungroup(selecting: selected, in: DragSample.nested())

    #expect(ungrouping == nil)
  }

  @Test(arguments: [["b", "c"], ["a", "b", "c"], ["c"]])
  func `group and then ungroup give the diagram back exactly`(selected: [String]) throws {
    let diagram = try DragSample.placed()
    let (grouping, grouped) = try Self.group(selecting: selected, in: diagram)
    let made = try #require(grouping)

    let (_, after) = try Self.ungroup(selecting: [made.item.rawValue], in: grouped)

    #expect(after == diagram)
  }

  @Test
  func `on a diagram never dragged, group and then ungroup differ only by the pins`() throws {
    let diagram = try DragSample.arranged()
    let (grouping, grouped) = try Self.group(selecting: ["c", "e"], in: diagram)
    let made = try #require(grouping)

    let (_, after) = try Self.ungroup(selecting: [made.item.rawValue], in: grouped)

    let unpinned = try Diagram(
      title: after.title,
      direction: after.direction,
      shapes: after.shapes.map { shape in
        var shape = shape
        if shape.position?.isPlacedByPerson == false {
          shape.position = nil
        }
        return shape
      },
      connectors: after.connectors,
      notes: after.notes.map { note in
        var note = note
        if note.position?.isPlacedByPerson == false {
          note.position = nil
        }
        return note
      },
    )
    #expect(unpinned == diagram)
  }

  @Test
  func `nothing is grouped or ungrouped while a gesture is under way`() throws {
    let diagram = try DragSample.nested()
    var session = try ArrangeSample.session(selecting: ["inner", "y"])
    try session.doubleClick("w", of: diagram)
    try #require(session.isEditingText)
    try session.select([Sample.identifier("inner"), Sample.identifier("y")])
    let scene = DragSample.scene(of: diagram)

    #expect(try session.grouping(with: Self.template(), on: scene, of: diagram) == nil)
    #expect(session.ungrouping(on: scene, of: diagram) == nil)
  }
}

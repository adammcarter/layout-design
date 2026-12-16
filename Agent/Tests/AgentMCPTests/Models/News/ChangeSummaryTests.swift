import CoreDiagram
import CoreGeometry
import CorePresets
import Testing
@testable import AgentMCP

/// The short lines that tell the agent what the person changed: net, in the agent's words,
/// naming items by id and name, never a coordinate.
struct ChangeSummaryTests {
  @Test
  func `a person's changes to Mermaid blocks each get their words`() throws {
    let seen = try shopDiagram().applying([
      .addFigure(mermaidBlock("calls", title: "Calls", position: laidOut(x: 600, y: 40))),
      .addFigure(mermaidBlock("states", position: laidOut(x: 600, y: 300))),
      .addFigure(mermaidBlock("rows", title: "Rows")),
    ])
    var calls = try #require(seen.figures.first)
    calls.title = "Payment calls"
    calls.source = "sequenceDiagram\n  Web->>Pay: charge"
    let now = try seen.applying([
      .changeFigure(calls),
      .move(identifier("states"), to: personPlaced(x: 900, y: 300)),
      .remove(identifier("rows")),
      .addFigure(mermaidBlock("model", title: "Model")),
    ])

    #expect(ChangeSummary.lines(from: seen, to: now) == [
      "added Mermaid block model \"Model\"",
      "removed Mermaid block rows \"Rows\"",
      """
      changed Mermaid block calls "Calls": retitled to "Payment calls", new text
      """,
      "moved states",
    ])
  }

  @Test
  func `a block's new size, notation or place in the list is told`() throws {
    let seen = try shopDiagram().applying([
      .addFigure(mermaidBlock("calls")),
      .addFigure(mermaidBlock("states")),
    ])
    var calls = try #require(seen.figures.first)
    calls.size = Size(width: 500, height: 400)
    calls.notation = try FigureNotation(validating: "plantuml")
    let now = try seen.applying([.changeFigure(calls), .reorder(identifier("calls"), place: 1)])

    #expect(ChangeSummary.lines(from: seen, to: now) == [
      "changed Mermaid block calls: notation from mermaid to plantuml",
      "resized calls",
      "reordered the Mermaid blocks",
    ])
  }

  @Test
  func `a block laid out by the layout alone is not told`() throws {
    let seen = try shopDiagram().applying([.addFigure(mermaidBlock("calls"))])
    let now = try seen.applying([.move(identifier("calls"), to: laidOut(x: 600, y: 40))])

    #expect(ChangeSummary.lines(from: seen, to: now).isEmpty)
  }

  @Test
  func `a removed box is told with what went with it`() throws {
    let seen = try shopDiagram()
    let now = try seen.applying([.remove(identifier("api"))])

    #expect(ChangeSummary.lines(from: seen, to: now) == [
      "removed service api \"API\" and its 1 arrow and 1 note",
    ])
  }

  @Test
  func `renames, tech, status, groups, arrows, notes, moves and sizes each get their words`(
  ) throws {
    let seen = try shopDiagram()
    var now = try seen.applying([
      .setTitle("Shop v2"),
      .setDirection(.right),
      .addShape(ShapePreset.queue.makeShape(
        id: identifier("jobs"),
        title: "Jobs",
        subtitle: "",
        detail: "",
        container: nil,
      )),
      .move(identifier("web"), to: personPlaced(x: 300, y: 40)),
      .resize(identifier("shop"), to: Size(width: 500, height: 400)),
    ])
    now = try changingShape("api", in: now) { api in
      api.title = "Gateway"
      api.subtitle = "Go"
      api.container = nil
      BadgePreset.new.apply(to: &api)
    }
    var call = try #require(now.connectors.first)
    call.to = try identifier("jobs")
    call.label = "calls"
    var note = try #require(now.notes.first)
    note.text = "Hot"
    note.pinnedTo = try identifier("web")
    now = try now.applying([.changeConnector(call), .changeNote(note)])

    #expect(ChangeSummary.lines(from: seen, to: now) == [
      "retitled the diagram \"Shop\" to \"Shop v2\"",
      "direction from down to right",
      "added queue jobs \"Jobs\"",
      """
      changed api "API": renamed to "Gateway", tech from "Swift" to "Go", status from existing \
      to new, moved out of shop
      """,
      """
      changed arrow web--api: re-pointed from web to jobs (was from web to api), relabelled \
      "orders" to "calls"
      """,
      "changed note-1: text \"Hot\", now about web (was api)",
      "moved web",
      "resized shop",
    ])
  }

  @Test
  func `a new kind, a note added and a note removed`() throws {
    let seen = try shopDiagram()
    var now = try changingShape("web", in: seen) { web in
      ShapePreset.person.apply(to: &web)
    }
    now = try now.applying([
      .remove(identifier("note-1")),
      .addNote(DiagramNote(
        id: identifier("note-2"),
        text: "Why?",
        pinnedTo: identifier("api"),
        position: nil,
      )),
    ])

    #expect(ChangeSummary.lines(from: seen, to: now) == [
      "changed web \"Web\": kind from client to person",
      "added note-2 \"Why?\" about api",
      "removed note-1 \"Busy\"",
    ])
  }

  @Test
  func `a plain shape's new colour is told in colour words`() throws {
    let box = try ShapePreset.rectangle.makeShape(
      id: identifier("box"),
      title: "Box",
      subtitle: "",
      detail: "",
      container: nil,
    )
    let seen = try Diagram(title: "Plan", direction: .down).applying([.addShape(box)])
    let now = try changingShape("box", in: seen) { box in
      ColorName.red.apply(to: &box)
    }

    let lines = ChangeSummary.lines(from: seen, to: now)

    #expect(lines.count == 1)
    #expect(lines.first?.hasPrefix("changed box \"Box\": colour ") == true)
    #expect(lines.first?.hasSuffix(" to red") == true)
  }

  @Test(arguments: [
    ("reorder", ["reordered the boxes"]),
    ("into a group", ["changed api \"API\": moved into shop"]),
    ("between groups", ["changed api \"API\": moved from shop into backend"]),
    ("description", ["changed api \"API\": description \"Takes orders\""]),
    (
      "arrow style",
      [
        """
        changed arrow web--api: tech from none to "HTTPS", kind from sync to plain, status from \
        existing to changed, arrows from end to both
        """,
      ]
    ),
    ("arrow added", ["added data arrow api--web \"rows\""]),
    ("arrow removed", ["removed arrow web--api"]),
    ("note freed", ["changed note-1: now free"]),
    (
      "long name",
      [
        """
        renamed api "API" to "A very long service name that goes on a…"
        """,
      ]
    ),
    ("restyled", ["changed api \"API\": restyled"]),
  ])
  func `every other kind of change has its own words`(
    change: String,
    expected: [String],
  ) throws {
    let (seen, now) = try diagrams(for: change)

    #expect(ChangeSummary.lines(from: seen, to: now) == expected)
  }

  @Test
  func `a change made by layout alone is not told`() throws {
    let seen = try shopDiagram()
    let now = try seen.applying([
      .move(identifier("api"), to: laidOut(x: 5, y: 5)),
    ])

    #expect(ChangeSummary.lines(from: seen, to: now).isEmpty)
  }

  @Test(arguments: [11, 12, 13, 30])
  func `a long summary stops at twelve lines and says how many more`(added: Int) throws {
    let seen = try shopDiagram()
    let edits = try (1 ... added).map { index in
      try DiagramEdit.addShape(ShapePreset.service.makeShape(
        id: identifier("box-\(index)"),
        title: "",
        subtitle: "",
        detail: "",
        container: nil,
      ))
    }
    let now = try seen.applying(edits)

    let lines = ChangeSummary.lines(from: seen, to: now)

    #expect(lines.count == min(added, 12))
    #expect(lines.first == "added service box-1")
    if added > 12 {
      #expect(lines.last == "and \(added - 11) more: call get_diagram")
    } else {
      #expect(lines.last == "added service box-\(added)")
    }
  }

  /// The diagram seen and the diagram now, for a named change.
  private func diagrams(for change: String) throws -> (Diagram, Diagram) {
    let shop = try shopDiagram()
    switch change {
    case "reorder":
      return try (shop, shop.applying([.reorder(identifier("web"), place: 0)]))
    case "into a group":
      let outside = try changingShape("api", in: shop) { api in
        api.container = nil
      }
      return (outside, shop)
    case "between groups":
      let seen = try shop.applying([.addShape(ShapePreset.group.makeShape(
        id: identifier("backend"),
        title: "Backend",
        subtitle: "",
        detail: "",
        container: nil,
      ))])
      let now = try changingShape("api", in: seen) { api in
        api.container = try? identifier("backend")
      }
      return (seen, now)
    case "long name":
      return try (shop, changingShape("api", in: shop) { api in
        api.title = "A very long service name that goes on and on."
      })
    case "description":
      return try (shop, changingShape("api", in: shop) { api in
        api.detail = "Takes orders"
      })
    default:
      return try connectorOrNoteDiagrams(for: change, from: shop)
    }
  }

  /// The diagram seen and the diagram now, for a named change to an arrow or a note, or a
  /// restyle.
  private func connectorOrNoteDiagrams(
    for change: String,
    from shop: Diagram,
  ) throws -> (Diagram, Diagram) {
    switch change {
    case "arrow style":
      var call = try #require(shop.connectors.first)
      call.subtitle = "HTTPS"
      ConnectorPreset.plain.apply(to: &call)
      ConnectorEnds.both.apply(to: &call)
      BadgePreset.changed.apply(to: &call)
      return try (shop, shop.applying([.changeConnector(call)]))
    case "arrow added":
      return try (shop, shop.applying([.addConnector(ConnectorPreset.data.makeConnector(
        id: identifier("api--web"),
        from: identifier("api"),
        to: identifier("web"),
        label: "rows",
        subtitle: "",
      ))]))
    case "arrow removed":
      return try (shop, shop.applying([.remove(identifier("web--api"))]))
    case "note freed":
      var note = try #require(shop.notes.first)
      note.pinnedTo = nil
      return try (shop, shop.applying([.changeNote(note)]))
    default:
      return try (shop, changingShape("api", in: shop) { api in
        api.cornerRadius = 99
      })
    }
  }

  private func personPlaced(
    x: Double,
    y: Double,
  ) -> DiagramPosition {
    DiagramPosition(point: Point(x: x, y: y), isPlacedByPerson: true)
  }

  private func laidOut(
    x: Double,
    y: Double,
  ) -> DiagramPosition {
    DiagramPosition(point: Point(x: x, y: y), isPlacedByPerson: false)
  }

  @Test
  func `the text puts each line after a dash`() {
    #expect(ChangeSummary.text(["one", "two"]) == "- one\n- two")
  }
}
